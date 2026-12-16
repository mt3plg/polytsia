// конфігурація firebase для середовища dev: окремий ios-застосунок у тому самому проєкті polytsia-lpnu
// (firebase apps:create IOS --bundle-id ua.lpnu.polytsia.polytsia.dev). плист — ios/config/dev
// ignore_for_file: type=lint
import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;

class DevFirebaseOptions {
  static const FirebaseOptions ios = FirebaseOptions(
    apiKey: 'AIzaSyDHYVOSw8fLyEN0AWkYqukziU-JU0cFWLI',
    appId: '1:673459761761:ios:21c46a72ac77be6804b020',
    messagingSenderId: '673459761761',
    projectId: 'polytsia-lpnu',
    storageBucket: 'polytsia-lpnu.firebasestorage.app',
    iosBundleId: 'ua.lpnu.polytsia.polytsia.dev',
  );
}
