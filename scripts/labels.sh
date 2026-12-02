#!/bin/bash
# Maintainer-run setup for the repository's contribution labels.
# Idempotent: --force creates missing labels and updates existing labels.
# Usage: bash scripts/labels.sh [--repo OWNER/REPO]; defaults to the current repo.
set -eu

repo=''
if [ "$#" -ne 0 ]; then
    if [ "$#" -ne 2 ] || [ "$1" != '--repo' ] || [ -z "$2" ]; then
        printf 'Usage: bash scripts/labels.sh [--repo OWNER/REPO]\n' >&2
        exit 2
    fi
    repo=$2
fi

lbl() {
    if [ -n "$repo" ]; then
        gh label create "$1" --color "$2" --description "$3" --force --repo "$repo"
    else
        gh label create "$1" --color "$2" --description "$3" --force
    fi
}

lbl 'good first issue' '7057ff' 'A small first contribution / Đóng góp nhỏ để bắt đầu'
lbl 'help wanted' '008672' 'Contributions welcome / Hoan nghênh đóng góp'
lbl 'field-correction' '0e8a16' 'Verified panel paths or commands / Đường dẫn hoặc lệnh panel đã xác minh'
lbl 'evasion' 'd93f0b' 'Missed technique, synthetic reproduction only / Kỹ thuật bỏ sót, chỉ tái hiện tổng hợp'
lbl 'false-positive' 'fbca04' 'Legitimate code flagged / Mã hợp lệ bị đánh dấu nhầm'
lbl 'signature' '5319e7' 'Detection patterns and regression controls / Mẫu phát hiện và đối chứng hồi quy'
lbl 'panel:directadmin' '1d76db' 'DirectAdmin paths and behavior / Đường dẫn và hành vi DirectAdmin'
lbl 'panel:plesk' '1d76db' 'Plesk paths and behavior / Đường dẫn và hành vi Plesk'
lbl 'panel:cpanel' '1d76db' 'cPanel paths and behavior / Đường dẫn và hành vi cPanel'
lbl 'panel:cyberpanel' '1d76db' 'CyberPanel paths and behavior / Đường dẫn và hành vi CyberPanel'
lbl 'panel:virtualmin' '1d76db' 'Virtualmin paths and behavior / Đường dẫn và hành vi Virtualmin'
lbl 'panel:hestiacp' '1d76db' 'HestiaCP paths and behavior / Đường dẫn và hành vi HestiaCP'
lbl 'webserver:nginx' '006b75' 'nginx paths and behavior / Đường dẫn và hành vi nginx'
lbl 'webserver:litespeed' '006b75' 'LiteSpeed editions and behavior / Phiên bản và hành vi LiteSpeed'
lbl 'docs:vi' '0075ca' 'Vietnamese documentation / Tài liệu tiếng Việt'
lbl 'docs:en' '0075ca' 'English documentation / Tài liệu tiếng Anh'
lbl 'ai-review' 'c5def5' 'Maintainer-requested AI review / Đánh giá AI do người duy trì yêu cầu'
