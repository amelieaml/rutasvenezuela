$ErrorActionPreference = "Stop"

$jdkHome = "C:\app\moren_y5x08d4\product\21c\dbhomeXE\jdk"
$env:JAVA_HOME = $jdkHome
$env:Path = "$jdkHome\bin;$env:Path"

$toolsDir = "C:\rutasvenezuela\reports\.tools"
$libDir   = "C:\rutasvenezuela\reports\lib"
$runnerDir = "C:\rutasvenezuela\reports\runner"

New-Item -ItemType Directory -Force -Path $toolsDir | Out-Null
New-Item -ItemType Directory -Force -Path $libDir | Out-Null

$mvnExe = "$toolsDir\apache-maven-3.9.9\bin\mvn.cmd"
if (-not (Test-Path $mvnExe)) {
    $mvnZip = "$toolsDir\maven.zip"
    Write-Host "Descargando Apache Maven 3.9.9..."
    [Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12
    Invoke-WebRequest -Uri "https://archive.apache.org/dist/maven/maven-3/3.9.9/binaries/apache-maven-3.9.9-bin.zip" -OutFile $mvnZip
    Expand-Archive -Path $mvnZip -DestinationPath $toolsDir -Force
    Remove-Item $mvnZip -Force
}

Write-Host "Descargando dependencias JasperReports 6.21.3..."
Push-Location $runnerDir
& $mvnExe -B dependency:copy-dependencies "-DoutputDirectory=$libDir" "-DincludeScope=runtime"
Pop-Location

Copy-Item "C:\app\moren_y5x08d4\product\21c\dbhomeXE\jdbc\lib\ojdbc8.jar" "$libDir\ojdbc8.jar" -Force

Write-Host "Compilando JasperRunner.java con JDK 8..."
New-Item -ItemType Directory -Force -Path "$runnerDir\classes" | Out-Null
& "$jdkHome\bin\javac.exe" -encoding UTF-8 -cp "$libDir\*" -d "$runnerDir\classes" "$runnerDir\JasperRunner.java"

Write-Host "Listo. JARs en $libDir :" (Get-ChildItem $libDir -Filter *.jar).Count
