#/bin/bash

docker run -v "$PWD":/src -w /src --user "builder" --rm  --name "dev-container" -it obc-build:local