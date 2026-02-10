npm run build 

npx cap sync android
cd android; .\gradlew assembleDebug
java -version



npx cap sync android; cd android; .\gradlew assembleDebug --no-daemon