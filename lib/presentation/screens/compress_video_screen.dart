import 'dart:io';

import 'package:flutter/material.dart';
import 'package:gal/gal.dart';
import 'package:image_picker/image_picker.dart';
import 'package:share_plus/share_plus.dart';
import 'package:video_compress/video_compress.dart';
import 'package:video_compressor/core/constants/app_constants.dart';
import 'package:video_compressor/core/extension/theme_ext.dart';
import 'package:video_compressor/core/extension/toast_ext.dart';
import 'package:video_compressor/core/utilities/video_utils.dart';
import 'package:video_compressor/core/utilities/work_files.dart';
import 'package:video_compressor/data/models/source_video.dart';
import 'package:video_compressor/presentation/screens/about_screen.dart';
import 'package:video_compressor/presentation/screens/video_player_screen.dart';
import 'package:video_compressor/presentation/widgets/app_bar.dart';
import 'package:video_compressor/presentation/widgets/app_logo.dart';
import 'package:video_compressor/presentation/widgets/custom_text_wg.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

/// The whole app: pick a video, pick a size, compress, then save or share.
class CompressVideoScreen extends StatefulWidget {
  const CompressVideoScreen({super.key});

  @override
  State<CompressVideoScreen> createState() => _CompressVideoScreenState();
}

class _CompressVideoScreenState extends State<CompressVideoScreen> {
  SourceVideo? _video;
  List<CompressPlan> _plans = const [];
  CompressLevel _level = CompressLevel.small;
  bool _opening = false;

  bool _busy = false;
  bool _stopping = false;
  final ValueNotifier<double> _progress = ValueNotifier(0);
  final Stopwatch _clock = Stopwatch();

  File? _output;
  int _outputBytes = 0;
  bool _saving = false;
  bool _saved = false;
  bool _sharing = false;

  late final Subscription _progressSub;

  /// Picking waits for this, so the clean-up can't delete a fresh pick.
  late final Future<void> _ready;

  @override
  void initState() {
    super.initState();
    _progressSub = VideoCompress.compressProgress$.subscribe(
      (percent) => _progress.value = percent.clamp(0, 100).toDouble(),
    );
    _ready = _start();
  }

  @override
  void dispose() {
    _progressSub.unsubscribe();
    _progress.dispose();
    super.dispose();
  }

  // ─── Pick ─────────────────────────────────────────────────────────────────

  /// Clears what the last run left, unless Android closed the app while the
  /// picker was open: then the chosen video is still waiting for us.
  Future<void> _start() async {
    final lost = await _lostPick();
    try {
      if (lost == null) {
        await WorkFiles.clearVideos();
      } else {
        await _open(lost);
      }
      await WorkFiles.clearCache();
    } catch (e) {
      debugPrint('CompressVideoScreen._start failed: $e');
    }
  }

  Future<File?> _lostPick() async {
    try {
      final lost = await ImagePicker().retrieveLostData();
      return lost.file == null ? null : File(lost.file!.path);
    } catch (e) {
      debugPrint('CompressVideoScreen._lostPick failed: $e');
      return null;
    }
  }

  Future<void> _pick() async {
    if (_opening || _busy) return;
    // Up before the picker closes: copying a big video takes a moment.
    setState(() => _opening = true);
    await _ready;

    XFile? picked;
    var failed = false;
    try {
      picked = await ImagePicker().pickVideo(source: ImageSource.gallery);
    } catch (e) {
      debugPrint('CompressVideoScreen._pick failed: $e');
      failed = true;
    }
    if (picked != null) return _open(File(picked.path));
    if (!mounted) return;
    setState(() => _opening = false);
    if (failed) {
      context.toastError(
        "Couldn't open that video. If your phone is almost full, free up some "
        'space and try again.',
      );
    }
  }

  Future<void> _open(File picked) async {
    if (!mounted) return;
    setState(() => _opening = true);
    SourceVideo? video;
    try {
      video = await SourceVideo.read(await WorkFiles.take(picked));
    } catch (e) {
      debugPrint('CompressVideoScreen._open failed: $e');
    }
    if (!mounted) return;
    setState(() {
      _opening = false;
      _video = video;
      _output = null;
      _saved = false;
      if (video == null) return;
      _plans = VideoUtils.plansFor(
        width: video.width,
        height: video.height,
        seconds: video.seconds,
        bytes: video.bytes,
      );
      if (!_plans.any((plan) => plan.level == _level)) {
        _level = _plans.last.level;
      }
    });
    if (video == null) {
      context.toastError("Couldn't read that video. Try another one.");
    }
  }

  // ─── Compress ─────────────────────────────────────────────────────────────

  Future<void> _run() async {
    final video = _video;
    if (video == null || _busy) return;
    final plan = _plans.firstWhere((plan) => plan.level == _level);

    setState(() {
      _busy = true;
      _stopping = false;
      _saved = false;
    });
    _progress.value = 0;
    _clock
      ..reset()
      ..start();
    await _keepScreenOn(true);

    File? output;
    var bytes = 0;
    var untouched = false;
    try {
      await WorkFiles.clearOutput();
      final info = await VideoCompress.compressVideo(
        video.file.path,
        // The one setting that takes our own bounds and bitrates.
        quality: VideoQuality.Res640x480Quality,
        includeAudio: true,
        bitRate: plan.videoBitrate,
        audioBitRate: VideoUtils.audioBitrate,
        resizeMinor: plan.level.minorBound,
        resizeMajor: plan.level.majorBound,
      );
      final produced = info?.file;
      // The compressor hands back the source itself when there was nothing to do.
      untouched = produced?.path == video.file.path;
      if (produced != null && !untouched) {
        output = await WorkFiles.nameOutput(produced);
        bytes = await output.length();
      }
    } catch (e) {
      debugPrint('CompressVideoScreen._run failed: $e');
      output = null;
    }

    _clock.stop();
    await _keepScreenOn(false);
    if (!mounted) return;
    final stopped = _stopping;
    setState(() {
      _busy = false;
      _stopping = false;
      _output = output;
      _outputBytes = bytes;
    });
    if (untouched) {
      context.toastInfo('This video is already as small as it gets');
    } else if (output == null && !stopped) {
      context.toastError(
        "Couldn't compress that video. If your phone is almost full, free up "
        'some space and try again.',
      );
    }
  }

  Future<void> _cancel() async {
    if (!_busy || _stopping) return;
    // _run finishes the job: it is still waiting for the compressor to let go.
    setState(() => _stopping = true);
    await VideoCompress.cancelCompression();
  }

  Future<void> _confirmStop() async {
    final stop = await context.confirm(
      title: 'Stop compressing?',
      message: "The smaller video isn't ready yet.",
      action: 'Stop',
      cancel: 'Keep going',
    );
    if (stop) await _cancel();
  }

  Future<void> _keepScreenOn(bool on) async {
    try {
      await WakelockPlus.toggle(enable: on);
    } catch (e) {
      debugPrint('CompressVideoScreen._keepScreenOn failed: $e');
    }
  }

  // ─── Result ───────────────────────────────────────────────────────────────

  Future<void> _save() async {
    final output = _output;
    if (output == null || _saving || _saved) return;
    setState(() => _saving = true);
    String? problem;
    try {
      // Only Android 10 and older ask anything here.
      final allowed =
          await Gal.hasAccess(toAlbum: true) ||
          await Gal.requestAccess(toAlbum: true);
      if (allowed) {
        await Gal.putVideo(output.path, album: AppConstants.album);
      } else {
        problem = "Allow storage in your phone's settings to save videos";
      }
    } on GalException catch (e) {
      debugPrint('CompressVideoScreen._save failed: $e');
      problem = e.type == GalExceptionType.notEnoughSpace
          ? 'Not enough space on your phone'
          : "Couldn't save to your gallery";
    }
    if (!mounted) return;
    setState(() {
      _saving = false;
      _saved = problem == null;
    });
    if (problem == null) {
      context.toastSuccess('Saved to your gallery');
    } else {
      context.toastError(problem);
    }
  }

  Future<void> _share() async {
    final output = _output;
    if (output == null || _sharing) return;
    setState(() => _sharing = true);
    try {
      await SharePlus.instance.share(
        ShareParams(files: [XFile(output.path, mimeType: 'video/mp4')]),
      );
    } catch (e) {
      debugPrint('CompressVideoScreen._share failed: $e');
      if (mounted) context.toastError("Couldn't share that video");
    }
    if (mounted) setState(() => _sharing = false);
  }

  void _preview() {
    final output = _output;
    if (output == null) return;
    Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (_) => VideoPlayerScreen(
          file: output,
          title: VideoUtils.formatSize(_outputBytes),
        ),
      ),
    );
  }

  // ─── UI ───────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final video = _video;
    return PopScope(
      canPop: !_busy,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _confirmStop();
      },
      child: Scaffold(
        appBar: CustomAppBar(
          title: AppConstants.appName,
          leading: const Center(child: AppLogo(size: 28)),
          actions: [
            IconButton(
              tooltip: 'About',
              icon: const Icon(Icons.info_outline),
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute<void>(builder: (_) => const AboutScreen()),
              ),
            ),
          ],
        ),
        body: SafeArea(
          top: false,
          bottom: false,
          child: Align(
            alignment: Alignment.topCenter,
            // Tablets: a readable column instead of one stretched edge to edge.
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: ListView(
                padding: EdgeInsets.fromLTRB(
                  16,
                  18,
                  16,
                  24 + MediaQuery.paddingOf(context).bottom,
                ),
                children: [
                  if (video == null || _opening)
                    ..._home(context)
                  else ...[
                    _sourceCard(context, video),
                    const SizedBox(height: 16),
                    if (_busy)
                      _progressCard(context)
                    else if (_output != null)
                      ..._result(context, video)
                    else
                      ..._levels(context),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _home(BuildContext context) => [
    const CustomText(
      text: 'Make a video smaller before you send, upload or store it.',
      textSize: 15,
      lineHeight: 1.4,
    ),
    const SizedBox(height: 18),
    _pickCard(context),
    const SizedBox(height: 22),
    _promise(
      context,
      Icons.phone_android,
      'Works on your phone',
      'Nothing is uploaded, so it uses no data.',
    ),
    _promise(
      context,
      Icons.lock_outline,
      'Your original stays the same',
      'The app makes a smaller copy and leaves the first one alone.',
    ),
    _promise(
      context,
      Icons.person_off_outlined,
      'No account, no ads',
      'Just choose a video and a size.',
    ),
  ];

  Widget _promise(
    BuildContext context,
    IconData icon,
    String title,
    String line,
  ) => Padding(
    padding: const EdgeInsets.only(bottom: 16),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 22, color: context.blue),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CustomText(text: title, shouldBold: true),
              const SizedBox(height: 2),
              CustomText(text: line, textSize: 13, color: context.softText),
            ],
          ),
        ),
      ],
    ),
  );

  Widget _pickCard(BuildContext context) => Material(
    color: context.blue.withValues(alpha: context.isDark ? 0.10 : 0.06),
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(16),
      side: BorderSide(color: context.blue.withValues(alpha: 0.45)),
    ),
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: _opening ? null : _pick,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 40),
        child: Column(
          children: [
            SizedBox.square(
              dimension: 44,
              child: _opening
                  ? const Padding(
                      padding: EdgeInsets.all(5),
                      child: CircularProgressIndicator(strokeWidth: 3),
                    )
                  : Icon(
                      Icons.video_library_outlined,
                      size: 44,
                      color: context.blue,
                    ),
            ),
            const SizedBox(height: 12),
            CustomText(
              text: _opening ? 'Opening video…' : 'Choose a video',
              textSize: 17,
              shouldBold: true,
              shouldCentre: true,
            ),
          ],
        ),
      ),
    ),
  );

  Widget _sourceCard(BuildContext context, SourceVideo video) {
    final shorter = video.width < video.height ? video.width : video.height;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: context.blackWhite.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: SizedBox.square(
              dimension: 72,
              child: video.thumbnail == null
                  ? ColoredBox(
                      color: context.blackWhite.withValues(alpha: 0.08),
                      child: Icon(Icons.movie_outlined, color: context.softText),
                    )
                  : Image.memory(
                      video.thumbnail!,
                      fit: BoxFit.cover,
                      excludeFromSemantics: true,
                    ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CustomText(text: 'Your video', color: context.softText),
                CustomText(
                  text: VideoUtils.formatSize(video.bytes),
                  textSize: 20,
                  shouldBold: true,
                ),
                CustomText(
                  text: [
                    '${shorter}p',
                    if (video.seconds > 0)
                      VideoUtils.formatDuration(video.seconds),
                  ].join(' · '),
                  textSize: 13,
                  color: context.softText,
                ),
              ],
            ),
          ),
          if (!_busy)
            TextButton(onPressed: _pick, child: const Text('Change')),
        ],
      ),
    );
  }

  List<Widget> _levels(BuildContext context) => [
    const CustomText(text: 'Choose a size', textSize: 15, shouldBold: true),
    const SizedBox(height: 10),
    for (final plan in _plans) _levelTile(context, plan),
    if (!_plans.any((plan) => plan.saves)) ...[
      const SizedBox(height: 4),
      _note(
        context,
        'This video is already small. Compressing it again may not make it '
        'any smaller.',
      ),
    ],
    const SizedBox(height: 12),
    FilledButton.icon(
      onPressed: _run,
      icon: const Icon(Icons.compress, size: 20),
      label: const Text('Compress', style: TextStyle(fontSize: 16)),
    ),
  ];

  Widget _levelTile(BuildContext context, CompressPlan plan) {
    final selected = plan.level == _level;
    final expected = plan.expectedBytes;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Semantics(
        inMutuallyExclusiveGroup: true,
        checked: selected,
        child: Material(
          color: selected
              ? context.blue.withValues(alpha: 0.10)
              : Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: BorderSide(
              color: selected ? context.blue : context.line,
              width: selected ? 1.6 : 1,
            ),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: () => setState(() => _level = plan.level),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
              child: Row(
                children: [
                  Icon(
                    selected
                        ? Icons.radio_button_checked
                        : Icons.radio_button_unchecked,
                    size: 20,
                    color: selected ? context.blue : context.softText,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        CustomText(
                          text: plan.level.label,
                          textSize: 15,
                          shouldBold: true,
                        ),
                        CustomText(
                          text: '${plan.level.blurb} · ${plan.minor}p',
                          textSize: 13,
                          color: context.softText,
                        ),
                      ],
                    ),
                  ),
                  if (expected != null) ...[
                    const SizedBox(width: 10),
                    CustomText(
                      text: plan.saves
                          ? '~${VideoUtils.formatSize(expected)}'
                          : 'No saving',
                      shouldBold: selected,
                      color: plan.saves ? context.blackWhite : context.amber,
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _progressCard(BuildContext context) => ValueListenableBuilder(
    valueListenable: _progress,
    builder: (context, percent, _) {
      final left = VideoUtils.timeLeft(_clock.elapsed, percent);
      return Column(
        children: [
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: _stopping || percent <= 0 ? null : percent / 100,
              minHeight: 10,
              backgroundColor: context.blackWhite.withValues(alpha: 0.1),
            ),
          ),
          const SizedBox(height: 14),
          CustomText(
            text: _stopping ? 'Stopping…' : 'Compressing… ${percent.round()}%',
            textSize: 16,
            shouldBold: true,
          ),
          const SizedBox(height: 4),
          CustomText(
            text: [
              if (left != null)
                'About ${VideoUtils.formatDuration(left.inMilliseconds / 1000)} '
                    'left.',
              'Keep the app open until it finishes.',
            ].join(' '),
            textSize: 13,
            color: context.softText,
            shouldCentre: true,
          ),
          const SizedBox(height: 10),
          TextButton(
            onPressed: _stopping ? null : _cancel,
            style: TextButton.styleFrom(foregroundColor: context.red),
            child: const Text('Cancel'),
          ),
        ],
      );
    },
  );

  List<Widget> _result(BuildContext context, SourceVideo video) {
    final grew = _outputBytes >= video.bytes;
    final color = grew ? context.amber : context.green;
    return [
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.10),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(
          children: [
            Wrap(
              alignment: WrapAlignment.center,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 12,
              children: [
                CustomText(
                  text: VideoUtils.formatSize(video.bytes),
                  textSize: 17,
                  color: context.softText,
                ),
                Icon(Icons.arrow_forward, size: 18, color: context.softText),
                CustomText(
                  text: VideoUtils.formatSize(_outputBytes),
                  textSize: 26,
                  shouldBold: true,
                  color: color,
                ),
              ],
            ),
            const SizedBox(height: 4),
            CustomText(
              text: grew
                  ? 'Your original is smaller, so keep that one.'
                  : '${VideoUtils.percentSmaller(video.bytes, _outputBytes)}% '
                        'smaller',
              shouldCentre: true,
              color: context.softText,
            ),
          ],
        ),
      ),
      const SizedBox(height: 16),
      FilledButton.icon(
        onPressed: _saving || _saved ? null : _save,
        style: FilledButton.styleFrom(
          disabledBackgroundColor: context.green.withValues(alpha: 0.14),
          disabledForegroundColor: context.green,
        ),
        icon: Icon(_saved ? Icons.check : Icons.download_outlined, size: 20),
        label: Text(
          _saving
              ? 'Saving…'
              : _saved
              ? 'Saved to gallery'
              : 'Save to gallery',
          style: const TextStyle(fontSize: 16),
        ),
      ),
      const SizedBox(height: 10),
      Row(
        children: [
          Expanded(
            child: OutlinedButton.icon(
              onPressed: _preview,
              icon: const Icon(Icons.play_circle_outline, size: 20),
              label: const Text('Preview'),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: OutlinedButton.icon(
              onPressed: _sharing ? null : _share,
              icon: const Icon(Icons.share_outlined, size: 20),
              label: const Text('Share'),
            ),
          ),
        ],
      ),
      const SizedBox(height: 14),
      Wrap(
        alignment: WrapAlignment.center,
        children: [
          TextButton(
            onPressed: () => setState(() => _output = null),
            child: const Text('Try another size'),
          ),
          TextButton(
            onPressed: _pick,
            child: const Text('Compress another video'),
          ),
        ],
      ),
    ];
  }

  Widget _note(BuildContext context, String text) => Container(
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: context.amber.withValues(alpha: 0.12),
      borderRadius: BorderRadius.circular(10),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(Icons.info_outline, size: 18, color: context.amber),
        const SizedBox(width: 10),
        Expanded(child: CustomText(text: text, textSize: 13)),
      ],
    ),
  );
}
