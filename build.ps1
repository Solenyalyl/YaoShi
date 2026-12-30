param([string]$Sdk="",[string]$OutFile="",[switch]$Test,[string]$SigningDir="")
$ErrorActionPreference="Stop"
Set-Location -LiteralPath $PSScriptRoot
if(!$Sdk) { $Sdk=$env:ANDROID_HOME }
if(!$Sdk) { $Sdk=$env:ANDROID_SDK_ROOT }
if(!$Sdk -and (Test-Path -LiteralPath '..\.tap-sdk')) { $Sdk='..\.tap-sdk' }
if(!$Sdk) {throw "Supply Android SDK via -Sdk or ANDROID_HOME"}
$Sdk=(Resolve-Path -LiteralPath $Sdk).Path
$platform=Join-Path $Sdk 'platforms\android-35\android.jar'
$bt=Join-Path $Sdk 'build-tools\35.0.1'
if(Test-Path -LiteralPath "$Sdk\android-35\android.jar") { $platform="$Sdk\android-35\android.jar"; $bt="$Sdk\android-15" }
if(!(Test-Path -LiteralPath "$bt\aapt2.exe")) { $bt="$Sdk\build-tools\35.0.0" }
if(!(Test-Path -LiteralPath $platform) -or !(Test-Path -LiteralPath "$bt\d8.bat")) {throw 'Install Android API 35 and build-tools 35.0.1'}
function Confirm-ZhishiCommand([string]$step) { if($LASTEXITCODE -ne 0){throw "$step failed ($LASTEXITCODE)"} }
$src=Join-Path $PSScriptRoot 'app\src\main'
$work=Join-Path $PSScriptRoot ('build\run_'+[guid]::NewGuid().ToString('N').Substring(0,8))
New-Item -ItemType Directory -Path "$work\gen","$work\classes","$work\dex" -Force | Out-Null
if($Test) {
    New-Item -ItemType Directory -Path "$work\tests" -Force | Out-Null
    javac --release 8 -encoding UTF-8 -d "$work\tests" "$src\java\cn\solenya\zhishi\Way.java" 'tests\WayTest.java'
    Confirm-ZhishiCommand "Compile tests"
    java -cp "$work\tests" cn.solenya.zhishi.WayTest
    Confirm-ZhishiCommand "Tests"
}
& "$bt\aapt2.exe" compile --dir "$src\res" -o "$work\resources.zip"
Confirm-ZhishiCommand "Resources"
& "$bt\aapt2.exe" link -I $platform --manifest "$src\AndroidManifest.xml" --java "$work\gen" -A "$src\assets" -0 wav -0 png --min-sdk-version 26 --target-sdk-version 35 -o "$work\base.apk" "$work\resources.zip"
Confirm-ZhishiCommand "Link"
$files=Get-ChildItem -LiteralPath "$src\java","$work\gen" -Recurse -Filter *.java | ForEach-Object {$_.FullName}
javac --release 8 -encoding UTF-8 -cp $platform -d "$work\classes" $files
Confirm-ZhishiCommand "Java"
jar cf "$work\code.jar" -C "$work\classes" .
Confirm-ZhishiCommand "Jar"
java -cp "$bt\lib\d8.jar" com.android.tools.r8.D8 --release --min-api 26 --lib $platform --output "$work\dex" "$work\code.jar"
Confirm-ZhishiCommand "D8"
Add-Type -AssemblyName System.IO.Compression.FileSystem
$zip=[IO.Compression.ZipFile]::Open("$work\base.apk",'Update')
try {
    foreach($dex in (Get-ChildItem -LiteralPath "$work\dex" -Filter '*.dex')) {
        [IO.Compression.ZipFileExtensions]::CreateEntryFromFile($zip,$dex.FullName,$dex.Name,[IO.Compression.CompressionLevel]::NoCompression) | Out-Null
    }
} finally { $zip.Dispose() }
& "$bt\zipalign.exe" -f -P 16 4 "$work\base.apk" "$work\aligned.apk"
Confirm-ZhishiCommand "Zipalign"
$sign=if($SigningDir) { $SigningDir } else { Join-Path $PSScriptRoot '.signing' }
New-Item -ItemType Directory -Path $sign -Force | Out-Null
if(!(Test-Path -LiteralPath "$sign\journal.p12") -and !(Test-Path -LiteralPath "$sign\local.pass")) {
    $buf=New-Object byte[] 32
    $rng=[Security.Cryptography.RandomNumberGenerator]::Create()
    $rng.GetBytes($buf)
    $rng.Dispose()
    [IO.File]::WriteAllText("$sign\local.pass",[Convert]::ToBase64String($buf))
}
$env:ZHISHI_SIGN_LOCAL=[IO.File]::ReadAllText("$sign\local.pass").Trim()
if(!$OutFile) { $OutFile=Join-Path $PSScriptRoot 'build\Medication.apk' }
try {
    if(!(Test-Path -LiteralPath "$sign\journal.p12")) {
        keytool -genkeypair -keystore "$sign\journal.p12" -alias zhishi -keyalg RSA -keysize 3072 -validity 10000 -storetype PKCS12 -storepass:env ZHISHI_SIGN_LOCAL -keypass:env ZHISHI_SIGN_LOCAL -dname "CN=Zhishi Android, O=Zhishi"
        Confirm-ZhishiCommand "Local signing key"
    }
    java -jar "$bt\lib\apksigner.jar" sign --ks "$sign\journal.p12" --ks-key-alias zhishi --ks-pass env:ZHISHI_SIGN_LOCAL --v4-signing-enabled false --out $OutFile "$work\aligned.apk"
    Confirm-ZhishiCommand "Sign"
} finally { $env:ZHISHI_SIGN_LOCAL=$null }
java -jar "$bt\lib\apksigner.jar" verify --verbose $OutFile
Confirm-ZhishiCommand "Verify"
& "$bt\zipalign.exe" -c -P 16 4 $OutFile
Confirm-ZhishiCommand "Alignment"
Get-Item -LiteralPath $OutFile | Select-Object FullName,Length

