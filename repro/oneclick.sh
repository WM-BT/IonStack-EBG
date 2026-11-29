#!/usr/bin/env bash
# 兼容入口：老文档里写的 oneclick.sh 仍然可用
exec bash "$(dirname "$0")/一键root.sh" "$@"
