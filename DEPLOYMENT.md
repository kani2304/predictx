# PredictX — Android Release Signing Guide
# ==========================================
# Follow these steps to sign your app for Play Store submission.

## Step 1 — Generate a keystore (run once, keep it safe)

```bash
keytool -genkey -v \
  -keystore predictx.keystore \
  -alias predictx \
  -keyalg RSA \
  -keysize 2048 \
  -validity 10000
```

Save the keystore file somewhere safe — you need it for every future update.

## Step 2 — Create android/key.properties (local only, never commit)

```
storePassword=YOUR_STORE_PASSWORD
keyPassword=YOUR_KEY_PASSWORD
keyAlias=predictx
storeFile=../predictx.keystore
```

## Step 3 — Update android/app/build.gradle

The build.gradle already reads from key.properties. Make sure this block exists:

```groovy
def keystoreProperties = new Properties()
def keystorePropertiesFile = rootProject.file('key.properties')
if (keystorePropertiesFile.exists()) {
    keystoreProperties.load(new FileInputStream(keystorePropertiesFile))
}

android {
    signingConfigs {
        release {
            keyAlias keystoreProperties['keyAlias']
            keyPassword keystoreProperties['keyPassword']
            storeFile keystoreProperties['storeFile'] ? file(keystoreProperties['storeFile']) : null
            storePassword keystoreProperties['storePassword']
        }
    }
    buildTypes {
        release {
            signingConfig signingConfigs.release
            minifyEnabled true
            shrinkResources true
            proguardFiles getDefaultProguardFile('proguard-android.txt'), 'proguard-rules.pro'
        }
    }
}
```

## Step 4 — Build release AAB

```bash
flutter build appbundle --release
```

The AAB will be at:
build/app/outputs/bundle/release/app-release.aab

## Step 5 — GitHub Secrets (for CI/CD)

Add these in GitHub → Settings → Secrets → Actions:

| Secret name                    | Value                                    |
|-------------------------------|------------------------------------------|
| KEYSTORE_BASE64               | base64 encoded content of predictx.keystore |
| KEYSTORE_PASSWORD             | Your store password                      |
| KEY_PASSWORD                  | Your key password                        |
| KEY_ALIAS                     | predictx                                 |
| GOOGLE_SERVICES_JSON          | Content of android/app/google-services.json |
| PLAY_STORE_SERVICE_ACCOUNT_JSON | Google Play service account JSON         |
| FIREBASE_SERVICE_ACCOUNT      | Firebase hosting service account JSON    |

To base64 encode your keystore:
```bash
base64 -i predictx.keystore | pbcopy   # macOS
certutil -encode predictx.keystore keystore.b64 && type keystore.b64  # Windows
```

## Step 6 — Play Store Setup

1. Go to play.google.com/console
2. Create app → package name: com.predictx.maintenance
3. Fill in store listing (title, description, screenshots)
4. Create Internal Testing track
5. Upload your AAB
6. Add test users → publish

## Step 7 — Trigger deployment

Push to main with [deploy] in commit message:
```bash
git commit -m "Release v1.0.0 [deploy]"
git push origin main
```

Or manually trigger from GitHub Actions → Run workflow.
