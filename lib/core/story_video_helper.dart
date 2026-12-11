import 'package:video_player/video_player.dart';

import 'story_video_helper_stub.dart'
    if (dart.library.js_interop) 'story_video_helper_web.dart'
    if (dart.library.io) 'story_video_helper_io.dart' as impl;

VideoPlayerController createLocalVideoController(String path) {
  return impl.createLocalVideoController(path);
}
