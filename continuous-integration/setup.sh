#!/bin/bash

# Elevate permissions
if [ $EUID != 0 ]; then
    sudo "$0" "$@"
    exit $?
fi

pacman -Syu --noconfirm --needed \
       awk \
       debugedit \
       fakeroot \
       file \
       flake8 \
       grep \
       intel-compute-runtime \
       nvidia-utils \
       python-black \
       python-pip \
       python-isort \
       shellcheck \
       sudo \
       tar \
    || exit $?

# Use PyPI's pylint, which pins a matching astroid. Revert to python-pylint once Arch catches up.
pip install --break-system-packages pylint || exit $?

echo Success! [$0]
