pipeline {
    agent any

    options {
        timestamps()
        timeout(time: 20, unit: 'MINUTES')
        disableConcurrentBuilds()
        buildDiscarder(logRotator(numToKeepStr: '10'))
    }

    environment {
        IMAGE_NAME     = 'demo-app'
        IMAGE_TAG      = "${env.BUILD_NUMBER}"
        CONTAINER_NAME = 'demo-app'
    }

    stages {
        stage('Checkout') {
            steps {
                checkout scm
            }
        }

        stage('Secret Scan (Gitleaks)') {
            steps {
                // Scans files in the workspace for committed secrets.
                sh '''
                    docker run --rm -v "$PWD:/repo" zricethezav/gitleaks:latest \
                        detect --source /repo --no-git --redact --exit-code 1
                '''
            }
        }

        stage('Install Dependencies') {
            steps {
                sh 'python3 -m venv venv'
                sh 'venv/bin/pip install -r requirements.txt'
                sh 'venv/bin/pip install bandit pip-audit'
            }
        }

        stage('Security Scans') {
            parallel {
                stage('Code Scan (Bandit)') {
                    steps {
                        // Fails on MEDIUM severity and above.
                        sh 'venv/bin/bandit -r app.py -ll'
                    }
                }
                stage('Dependency Scan (pip-audit)') {
                    steps {
                        sh 'venv/bin/pip-audit -r requirements.txt'
                    }
                }
            }
        }

        stage('Testing') {
            steps {
                sh 'venv/bin/python -m pytest -v'
            }
        }

        stage('Docker Build') {
            steps {
                sh 'docker build -t $IMAGE_NAME:$IMAGE_TAG -t $IMAGE_NAME:latest .'
            }
        }

        stage('Image Scan (Trivy)') {
            steps {
                // Fails on HIGH or CRITICAL vulnerabilities that have a fix available.
                sh '''
                    docker run --rm \
                        -v /var/run/docker.sock:/var/run/docker.sock \
                        -v trivy-cache:/root/.cache/ \
                        aquasec/trivy:latest image \
                        --severity HIGH,CRITICAL --ignore-unfixed --exit-code 1 \
                        $IMAGE_NAME:$IMAGE_TAG
                '''
            }
        }

        stage('Deploy') {
            // Deploy only from main (or from a plain, non-multibranch job).
            when {
                expression { env.BRANCH_NAME == null || env.BRANCH_NAME == 'main' }
            }
            steps {
                sh '''
                    PREVIOUS_IMAGE=$(docker inspect -f '{{.Config.Image}}' $CONTAINER_NAME 2>/dev/null || true)

                    docker rm -f $CONTAINER_NAME || true
                    docker run -d --name $CONTAINER_NAME \
                        --restart unless-stopped \
                        -p 5000:5000 $IMAGE_NAME:$IMAGE_TAG

                    if ! bash scripts/validate.sh; then
                        echo "Health check failed. Rolling back."
                        docker rm -f $CONTAINER_NAME || true
                        if [ -n "$PREVIOUS_IMAGE" ]; then
                            docker run -d --name $CONTAINER_NAME \
                                --restart unless-stopped \
                                -p 5000:5000 "$PREVIOUS_IMAGE"
                            echo "Rolled back to $PREVIOUS_IMAGE"
                        fi
                        exit 1
                    fi
                '''
            }
        }
    }

    post {
        always {
            sh 'docker image prune -f || true'
        }
        success {
            echo "Build ${env.BUILD_NUMBER} deployed as ${env.IMAGE_NAME}:${env.IMAGE_TAG}"
        }
        failure {
            echo "Build ${env.BUILD_NUMBER} failed. Check the stage that turned red."
        }
    }
}
