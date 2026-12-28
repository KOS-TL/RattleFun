# syntax=docker/dockerfile:1

# 构建阶段：用完整 Rattle 工具链证明并编译 verified/ 中的 CLI。
#
# 两点如实说明：
# 1. 这个镜像是社区非官方构建（https://github.com/nwnuyhs/rattle-docker），不是 Anthropic 官方产物，
#    因此按 digest 固定，避免 :full 浮动标签在无提示的情况下换掉工具链。
# 2. --proved 会在生成可执行文件前检查 verified/ 中的 AnTT 证明。
FROM --platform=linux/amd64 ghcr.io/nwnuyhs/rattle@sha256:311298f7b81fefd0b96c1842b34e4d186b3b70daa3c72e475b139d0c92022126 AS build

WORKDIR /src

# 仅复制生产 crate 的源码和证明，不把编译失败的反例 crate 放入构建阶段。
COPY verified/src ./verified/src
COPY verified/proofs ./verified/proofs

# Rattle 只支持 x86-64（需要 AVX2）；--proved 验证同一份源码和证明后才生成二进制。
RUN rattle-run --proved --build-only --release -o /src/half /src/verified

# 运行阶段：scratch（空镜像），只有这一个静态二进制。
# 这里同样固定 amd64：Rattle 产物是 x86-64，镜像不能被标成 arm64 然后在 arm64 上 exec 失败。
FROM --platform=linux/amd64 scratch

COPY --from=build /src/half /usr/local/bin/half

# 用数字 UID/GID 指定非 root 用户；scratch 里没有 /etc/passwd，因此不能用用户名
USER 65532:65532

ENTRYPOINT ["/usr/local/bin/half"]
