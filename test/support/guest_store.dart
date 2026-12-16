import 'package:lumora/preferences.dart';

PreferenceStore returningGuestStore() {
  String? data = '{"version":1,"language":"en","onboardingComplete":true}';
  return PreferenceStore(
    read: () async => data,
    write: (value) async {
      data = value;
    },
  );
}
