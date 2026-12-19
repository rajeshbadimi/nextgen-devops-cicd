pipeline {
    agent any

    options {
        timestamps()
        buildDiscarder(logRotator(numToKeepStr: '15'))
        disableConcurrentBuilds()
    }

    environment {
        IMAGE_NAME = "ghcr.io/rajeshbadimi/nextgen-devops-cicd"
        IMAGE_TAG  = "sha-${env.GIT_COMMIT?.take(7) ?: 'local'}"
    }

    stages {
        stage('Quality & Validation') {
            parallel {
                stage('Lint & Test (Python)') {
                    steps {
                        sh '''
                            python3 -m venv .venv
                            .venv/bin/pip install -r requirements-dev.txt
                            .venv/bin/ruff check app tests
                            .venv/bin/ruff format --check app tests
                            .venv/bin/pytest --cov-fail-under=75
                        '''
                    }
                }
                stage('Helm & OpenTofu Validate') {
                    steps {
                        sh '''
                            helm lint charts/devops-app
                            helm template devops-app charts/devops-app -f charts/devops-app/values-prod.yaml > /dev/null
                            cd infra/terraform
                            tofu fmt -check -recursive
                            tofu init -backend=false
                            tofu validate
                        '''
                    }
                }
            }
        }

        stage('Build & Smoke Test Container') {
            steps {
                sh '''
                    docker build --build-arg GIT_SHA=${IMAGE_TAG} -t ${IMAGE_NAME}:${IMAGE_TAG} .
                    CID=$(docker run -d -p 18000:8000 --read-only --tmpfs /tmp --cap-drop=ALL ${IMAGE_NAME}:${IMAGE_TAG})
                    trap "docker rm -f ${CID}" EXIT
                    bash scripts/smoke-test.sh http://127.0.0.1:18000
                '''
            }
        }

        stage('Supply-Chain Security (Trivy + SBOM)') {
            steps {
                sh '''
                    trivy image --severity HIGH,CRITICAL --ignore-unfixed ${IMAGE_NAME}:${IMAGE_TAG}
                    trivy image --format cyclonedx --output sbom.cdx.json ${IMAGE_NAME}:${IMAGE_TAG}
                '''
                archiveArtifacts artifacts: 'sbom.cdx.json', fingerprint: true
            }
        }

        stage('Deploy via Helm (Main Branch)') {
            when {
                branch 'main'
            }
            steps {
                sh '''
                    helm upgrade --install devops-app ./charts/devops-app \
                      --namespace devops-app --create-namespace \
                      --set image.repository=${IMAGE_NAME} \
                      --set image.tag=${IMAGE_TAG} \
                      --atomic --wait
                '''
            }
        }
    }

    post {
        always {
            cleanWs()
        }
        failure {
            echo "Pipeline failed for ${env.JOB_NAME} #${env.BUILD_NUMBER} — inspect logs and rollback if needed."
        }
    }
}
