clear

IMAGE=multinerd/holyarrs-cifs
VERSION="$(cat VERSION)-cifs"

docker build \
    -f Dockerfile.cifs \
    -t "$IMAGE:latest" \
    -t "$IMAGE:$VERSION" \
    . && \
docker push "$IMAGE:$VERSION" && \
docker push "$IMAGE:latest"
