set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")/.."

readonly IMAGE="${OBC_IMAGE:-obc-build:local}"

ttyFlag=()
[[ -t 0 ]] && ttyFlag=(-t)

exec docker run --rm -i "${ttyFlag[@]}" \
    --user "$(id -u):$(id -g)" \
    -e HOME=/tmp \
    -v "$PWD":/src -w /src \
    "$IMAGE" "${@:-bash}"