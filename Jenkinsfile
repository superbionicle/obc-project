pipeline {
    agent none

    options {
        timestamps()
        ansiColor("xterm")
        timeout(time: 30, unit: "MINUTES")
        buildDiscarder(logRotator(numToKeepStr: "30", artifactNumToKeepStr: "10"))
        disableConcurrentBuilds(abortPrevious: true)
    }

    triggers {
        pollSCM("H/5 * * * *")
    }

    environment {
        HOME = "/tmp"
    }

    stages {
        stage("Setup"){
            agent {
                label "linux"
            }
            steps {
                script {
                    env.OBC_IMAGE = readFile("ci/IMAGE").trim()
                }
                echo "Image de build : ${env.OBC_IMAGE}"
            }
        }
        stage("Build"){
            agent {
                docker{
                    image "${env.OBC_IMAGE}";
                    label "linux"
                }
            }
            steps {
                sh label: "Configure, build, test", script: "cmake --workflow --preset ci"
            }
            post {
                cleanup {
                    cleanWs()
                }
            }
        }
    }
}
