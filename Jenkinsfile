
pipeline {
    agent any

    options {
        timestamps()
        timeout(time: 15, unit: 'MINUTES')
    }

    environment {
        IMAGE_NAME = 'devops-pulse-ci'
    }

    stages {

        stage('Checkout') {
            steps {
                checkout scm
            }
        }

        stage('Install Dependencies') {
            steps {
                sh '''
                    python3 -m venv .venv
                    .venv/bin/pip install --upgrade pip
                    .venv/bin/pip install -r application/requirements-dev.txt
                    npm ci --engine-strict
                '''
            }
        }

        stage('Unit Tests') {
            steps {
                sh '''
                    PYTHONPATH=application .venv/bin/python -m pytest \
                        --cov=application \
                        --cov-report=term-missing \
                        --cov-report=xml:coverage.xml \
                        -v application/tests/
                '''
            }
        }

        stage('JavaScript Unit Tests') {
            steps {
                sh '''
                    npm run test:coverage
                    test -s coverage/lcov.info
                    grep -Fxq 'SF:application/static/js/dashboard.js' coverage/lcov.info
                '''
            }
        }

        stage('npm Security Audit') {
            steps {
                sh '''
                    npm audit --audit-level=high
                '''
            }
        }

        stage('SonarQube Analysis') {
            steps {
                script {
                    def scannerHome = tool 'SonarScanner'

                    withSonarQubeEnv('SonarQube') {
                        sh """
                            ${scannerHome}/bin/sonar-scanner \
                                -Dsonar.projectKey=DevOps-Pulse \
                                -Dsonar.projectName='DevOps Pulse' \
                                -Dsonar.sources=application \
                                -Dsonar.tests=application/tests,frontend-tests \
                                -Dsonar.javascript.lcov.reportPaths=coverage/lcov.info \
                                -Dsonar.python.version=3.12 \
                                -Dsonar.python.coverage.reportPaths=coverage.xml \
                                -Dsonar.exclusions=application/tests/**,**/__pycache__/** \
                                -Dsonar.sourceEncoding=UTF-8
                        """
                    }
                }
            }
        }

        stage('Quality Gate') {
            steps {
                timeout(time: 5, unit: 'MINUTES') {
                    script {
                        def qualityGate = waitForQualityGate()
                        if (qualityGate.status != 'OK') {
                            error "Quality Gate failed: ${qualityGate.status}"
                        }
                    }
                }
            }
        }

	stage('Trivy Filesystem Scan') {
            steps {
                sh '''
                    trivy fs \
                        --scanners vuln,misconfig,secret \
                        --detection-priority comprehensive \
                        --exit-code 1 \
                        --severity HIGH,CRITICAL \
                        .
                '''
            }
        }

        stage('Docker Build') {
            steps {
                sh '''
                    docker build -t ${IMAGE_NAME}:${BUILD_NUMBER} .
                '''
            }
        }

	stage('Trivy Image Scan') {
   		 steps {
        		sh '''
            			trivy image \
                		--exit-code 1 \
                		--severity HIGH,CRITICAL \
                		--ignore-unfixed \
                		${IMAGE_NAME}:${BUILD_NUMBER}
        		'''
    		}
	}

        stage('Container Health Validation') {
            steps {
                sh '''
                    set -eu

                    CONTAINER_NAME="devops-pulse-ci-${BUILD_NUMBER}"
                    docker run -d --name "$CONTAINER_NAME" \
                        -p 127.0.0.1::8000 \
                        "${IMAGE_NAME}:${BUILD_NUMBER}"

                    HOST_PORT=$(docker port "$CONTAINER_NAME" 8000/tcp | sed 's/.*://')

                    for i in $(seq 1 20); do
                        if curl --fail --silent \
                            "http://127.0.0.1:${HOST_PORT}/health"; then
                            echo "Application health check passed"
                            exit 0
                        fi
                        sleep 2
                    done

                    echo "Application health check failed"
                    docker logs "$CONTAINER_NAME"
                    exit 1
                '''
            }
        }

        stage('Push Image to Amazon ECR') {
            steps {
                sh '''
                    set -eu

                    AWS_REGION="us-east-1"
                    AWS_ACCOUNT_ID="447267488472"
                    ECR_REPOSITORY="devops-pulse"
                    ECR_REGISTRY="${AWS_ACCOUNT_ID}.dkr.ecr.${AWS_REGION}.amazonaws.com"

                    echo "Authenticating with Amazon ECR..."

                    aws ecr get-login-password --region "$AWS_REGION" \
                        | docker login --username AWS --password-stdin "$ECR_REGISTRY"

                    echo "Tagging Docker image..."

                    docker tag "${IMAGE_NAME}:${BUILD_NUMBER}" \
                        "${ECR_REGISTRY}/${ECR_REPOSITORY}:${BUILD_NUMBER}"

                    echo "Pushing image to Amazon ECR..."

                    docker push "${ECR_REGISTRY}/${ECR_REPOSITORY}:${BUILD_NUMBER}"

                    echo "Image successfully pushed to Amazon ECR"
                '''
            }
        }
    }

    post {
        always {
            sh '''
                CONTAINER_NAME="devops-pulse-ci-${BUILD_NUMBER}"
                docker rm -f "$CONTAINER_NAME" 2>/dev/null || true
            '''
        }
    }
}

