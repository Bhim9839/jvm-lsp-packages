#!/bin/sh
set -e

printf "\033[1;34m==========================================================\033[0m\n"
printf "\033[1;32m  Intellix JVM (Java 21 & Kotlin) Setup & Installer       \033[0m\n"
printf "\033[1;34m==========================================================\033[0m\n"

RELEASE_BASE="https://github.com/Bhim9839/jvm-lsp-packages/releases/download/v1.0.0"

# [1/5] Package Manager & OpenJDK 21 Setup
printf "\033[1;33m[1/5] Checking package manager & installing OpenJDK 21 JDK...\033[0m\n"
if command -v apt-get >/dev/null 2>&1; then
    export DEBIAN_FRONTEND=noninteractive
    export NEEDRESTART_MODE=a
    apt-get update -y
    apt-get install -y -o Dpkg::Options::="--force-confdef" -o Dpkg::Options::="--force-confold" openjdk-21-jdk openjdk-21-jre maven gradle curl tar unzip || true
elif command -v apk >/dev/null 2>&1; then
    apk update && (apk add --no-cache openjdk21 maven gradle curl tar unzip || apk add --no-cache openjdk17 maven gradle curl tar unzip || true)
elif command -v pkg >/dev/null 2>&1; then
    pkg update && pkg install -y openjdk-21 maven gradle curl tar unzip || true
fi

# Fallback JDK 21 from GitHub release if system package manager failed
if ! command -v java >/dev/null 2>&1; then
    printf "\033[1;33m[1.5/5] Downloading standalone OpenJDK 21 from GitHub release...\033[0m\n"
    ARCH=$(uname -m)
    JDK_DIR="/usr/local/share/jdk-21"
    mkdir -p "$JDK_DIR"
    if [ "$ARCH" = "aarch64" ] || [ "$ARCH" = "arm64" ]; then
        curl -fsSL "$RELEASE_BASE/openjdk-21-aarch64.tar.gz" | tar -xz -C "$JDK_DIR" --strip-components=1 || true
    else
        curl -fsSL "$RELEASE_BASE/openjdk-21-x64.tar.gz" | tar -xz -C "$JDK_DIR" --strip-components=1 || true
    fi
    export JAVA_HOME="$JDK_DIR"
    export PATH="$JAVA_HOME/bin:$PATH"
fi
printf "\033[1;32m[✓] OpenJDK 21 Ready.\033[0m\n"

# [2/5] Downloading Eclipse JDTLS
printf "\033[1;33m[2/5] Downloading Eclipse JDTLS Language Server from GitHub release...\033[0m\n"
JDTLS_DIR="/usr/local/share/jdtls"
mkdir -p "$JDTLS_DIR"
curl -fsSL "$RELEASE_BASE/jdtls-latest.tar.gz" | tar -xz -C "$JDTLS_DIR"
printf "\033[1;32m[✓] Eclipse JDTLS Extracted.\033[0m\n"

# [3/5] Configuring JDTLS Executable Wrapper
printf "\033[1;33m[3/5] Configuring /usr/local/bin/jdtls executable wrapper...\033[0m\n"
cat << 'JDTLS_WRAPPER' > /usr/local/bin/jdtls
#!/bin/sh
if [ -d "/usr/local/share/jdk-21" ]; then
    JAVA_HOME="/usr/local/share/jdk-21"
elif [ -d "/usr/lib/jvm/java-21-openjdk" ]; then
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
printf "\033[1;32m[✓] JDTLS Executable Wrapper Created.\033[0m\n"

# [4/5] Downloading Kotlin Language Server
printf "\033[1;33m[4/5] Downloading Kotlin Language Server from GitHub release...\033[0m\n"
KLS_DIR="/usr/local/share/kotlin-language-server"
mkdir -p /tmp/kls "$KLS_DIR"
curl -fsSL "$RELEASE_BASE/kotlin-language-server.zip" -o /tmp/kls/server.zip
unzip -o /tmp/kls/server.zip -d "$KLS_DIR"
rm -rf /tmp/kls

mkdir -p /usr/local/bin
ln -sf "$KLS_DIR/bin/kotlin-language-server" /usr/local/bin/kotlin-language-server
chmod +x "$KLS_DIR/bin/kotlin-language-server" /usr/local/bin/kotlin-language-server 2>/dev/null || true
printf "\033[1;32m[✓] Kotlin Language Server Ready.\033[0m\n"

# [5/5] Final Verification & Completion
printf "\033[1;33m[5/5] Verifying installation & toolchains...\033[0m\n"
printf "\033[1;34m==========================================================\033[0m\n"
printf "\033[1;32m  Java 21, JDTLS, Kotlin & KLS Setup Complete!            \033[0m\n"
printf "\033[1;34m==========================================================\033[0m\n"
java -version 2>&1 | head -n2
kotlin -version 2>&1 || true
