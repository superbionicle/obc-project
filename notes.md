# Notes sur le projet

# Jenkins
Simple theme plugin + code suivant :
```css
.pipeline-annotated {
     display: none; 
}
.pipeline-new-node {
      display: none; 
}
```

# Installation d'un agent Jenkins
En tant que `jenkins`, une fois la clef SSH générée, la copier dans `.ssh/authorized_keys` pour qu'elle soit considérée comme valide auprès de Jenkins
Attention à la taille de `/tmp` : si trop faible, ne démarrera pas. `/tmp` se base sur la taille de la RAM, donc soit augmenter la RAM, soit l'indexer sur la taille du disque soit diminuer le seuil dans Jenkins

Installations nécessaires :
- java 21
- docker : https://docs.docker.com/engine/install/debian/ + https://docs.docker.com/engine/install/linux-postinstall/#add-your-user-to-the-docker-group
- git

Commandes lancées en plus :
- `install -d -o jenkins /var/cache/ci/{uv,fetchcontent,ccache}`
- `crontab -e` avec `0 9 * * 0 docker system prune -af --filter "until=168h"`, avec l'aide de https://crontab.guru/

# Erreurs CMake
```shell
CMake Error at CMakeLists.txt:2 (project):
  No CMAKE_C_COMPILER could be found.



CMake Error at CMakeLists.txt:2 (project):
  No CMAKE_CXX_COMPILER could be found.



CMake Error at CMakeLists.txt:2 (project):
  No CMAKE_ASM_COMPILER could be found.
```
Solution : `sudo xcode-select --reset`