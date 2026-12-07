#!/bin/bash

SCRIPT_DIR="$( cd "$( dirname "${BASH_SOURCE[0]}" )" && pwd )"
ROOT_DIR=$(realpath "$SCRIPT_DIR/..")

source /etc/os-release || exit $?

if [ $ID != "arch" ]; then
    # If not on Arch, build Docker image and re-run this script inside container
    podman build -t arch-deployment --build-arg UID=$(id -u) -f ${ROOT_DIR}/deployment/Dockerfile . || exit $?
    podman run --rm \
        --userns=keep-id \
        -e SSH_AUTH_SOCK -v $SSH_AUTH_SOCK:$SSH_AUTH_SOCK:ro \
        --volume ~/.gitconfig:/home/deploymentuser/.gitconfig \
        --security-opt label=disable \
        -it arch-deployment \
        "$0" "$@"
else
    # This block only works on Arch
    ssh-add -l || { echo "No usable SSH agent/keys (SSH_AUTH_SOCK=$SSH_AUTH_SOCK)"; exit 1; }

    TMP_DIR=$(mktemp --tmpdir --directory zivid-aur-update-XXXX)
    BUILD_DIR=$TMP_DIR/build
    GIT_DIR=$TMP_DIR/git

    $SCRIPT_DIR/generate_all_pkgbuilds.sh $BUILD_DIR || exit $?

    mkdir -p $GIT_DIR || exit $?
    cd $GIT_DIR || exit $?
    for packageDir in "$BUILD_DIR"/*; do
        package=$(basename $packageDir)
        git clone ssh://aur@aur.archlinux.org/$package.git || exit $?
        pushd $package || exit $?
        cp $packageDir/* . || exit $?
        pkgver=$(grep pkgver PKGBUILD |cut -d"'" -f2)
        makepkg --printsrcinfo > .SRCINFO || exit $?
        git add $(ls -A) || exit $?
        git commit -m"Version $pkgver"
        git push --set-upstream origin master || exit $?
        popd || exit $?
    done
fi
