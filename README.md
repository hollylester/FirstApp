# Lunar Mood

A private, offline Flutter mood journal that pairs each daily check-in with the moon phase.

## Run on a Pixel 8 / API 35

1. Install Flutter and Android Studio.
2. In Android Studio's Device Manager, create a **Pixel 8** using an **API 35** system image.
3. From this directory run:

   ```powershell
   flutter create --platforms=android .
   flutter pub get
   flutter run
   ```

The first command creates or refreshes the standard Android host files if they are not already present. The Dart source and dependencies in this project are preserved.

Mood entries are saved locally using `shared_preferences`; the app does not request network or location access. Moon phases are calculated offline from the synodic month and are intended for reflective tracking rather than astronomical observation.
