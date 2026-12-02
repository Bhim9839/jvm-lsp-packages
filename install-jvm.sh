#!/bin/sh
set -e

echo "=========================================================="
echo "  Intellix JVM (Java 21 & Kotlin) LSP Setup & Installer  "
echo "=========================================================="

# 1. Install OpenJDK 21, Maven, Gradle, Kotlin
if command -v apt-get >/dev/null 2>&1; then
    export DEBIAN_FRONTEND=noninteractive
    apt-get update && apt-get install -y openjdk-21-jdk openjdk-21-jre kotlin maven gradle curl tar unzip
elif command -v apk >/dev/null 2>&1; then
    apk update && (apk add --no-cache openjdk21 kotlin maven gradle curl tar unzip 2>/dev/null || apk add --no-cache openjdk17 kotlin maven gradle curl tar unzip 2>/dev/null || true)
elif command -v pkg >/dev/null 2>&1; then
    pkg update && pkg install -y openjdk-21 kotlin maven gradle curl tar unzip
fi

RELEASE_BASE="https://github.com/Bhim9839/jvm-lsp-packages/releases/download/v1.0.0"

# 2. Setup Eclipse JDTLS for Java
echo "[*] Downloading & configuring Eclipse JDTLS from GitHub release..."
JDTLS_DIR="/usr/local/share/jdtls"
mkdir -p "$JDTLS_DIR"
curl -fsSL "$RELEASE_BASE/jdtls-latest.tar.gz" | tar -xz -C "$JDTLS_DIR"

cat << 'JDTLS_WRAPPER' > /usr/local/bin/jdtls
#!/bin/sh
if [ -d "/usr/lib/jvm/java-21-openjdk" ]; then
    JAVA_HOME="/usr/lib/jvm/java-21-openjdk"
elif [ -d "/usr/lib/jvm/java-21-openjdk-amd64" ]; then
    JAVA_HOME="/usr/lib/jvm/java-21-openjdk-amd64"
elif [ -d "/usr/lib/jvm/java-21-openjdk-arm64" ]; then
    JAVA_HOME="/usr/lib/jvm/java-21-openjdk-arm64"
elif [ -d "/usr/lib/jvm/default-jvm" ]; then
    JAVA_HOME="/usr/lib/jvm/default-jvm"
fi
JAVA_HOME=${JAVA_HOME:-/usr/lib/jvm/default-jvm}
JDTLS_HOME=/usr/local/share/jdtls
LAUNCHER=$(ls $JDTLS_HOME/plugins/org.eclipse.equinox.launcher_*.jar 2>/dev/null | head -n1)
exec "$JAVA_HOME/bin/java" -Declipse.application=org.eclipse.jdt.ls.core.id1 -Ddosgi.requiredJavaVersion=17 -XX:+UseParallelGC -Xmx1G -jar "$LAUNCHER" -configuration "$JDTLS_HOME/config_linux" -data "$HOME/.cache/jdtls-workspace" "$@"
JDTLS_WRAPPER
chmod +x /usr/local/bin/jdtls

# 3. Setup Kotlin Language Server for Kotlin
echo "[*] Downloading & configuring Kotlin Language Server from GitHub release..."
KLS_DIR="/usr/local/share/kotlin-language-server"
mkdir -p /tmp/kls "$KLS_DIR"
curl -fsSL "$RELEASE_BASE/kotlin-language-server.zip" -o /tmp/kls/server.zip
unzip -o /tmp/kls/server.zip -d "$KLS_DIR"
rm -rf /tmp/kls

mkdir -p /usr/local/bin
ln -sf "$KLS_DIR/bin/kotlin-language-server" /usr/local/bin/kotlin-language-server
chmod +x "$KLS_DIR/bin/kotlin-language-server" /usr/local/bin/kotlin-language-server 2>/dev/null || true

echo "=========================================================="
echo "  Java 21, JDTLS, Kotlin & KLS Installed Successfully!    "
echo "=========================================================="
java -version
kotlin -version
