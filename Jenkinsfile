// Trusted local CD lab only. Configure Pipeline from SCM on dev (or master),
// never a multibranch job that automatically executes public/fork PRs.
pipeline {
    agent { label 'docker-lab' }
    options {
        disableConcurrentBuilds()
        skipDefaultCheckout(true)
        timeout(time: 30, unit: 'MINUTES')
        buildDiscarder(logRotator(numToKeepStr: '15'))
    }
    parameters {
        string(name: 'IMAGE_DIGEST', defaultValue: '', description: 'sha256:... from successful GitHub Actions jenkins-release artifact')
        string(name: 'SOURCE_COMMIT', defaultValue: '', description: '40-character Git commit from the same artifact')
        booleanParam(name: 'PRIVATE_PACKAGE', defaultValue: false, description: 'Use Jenkins credential ghcr-read for private GHCR package')
    }
    stages {
        stage('Checkout trusted CD scripts') {
            steps {
                deleteDir()
                checkout scm
            }
        }
        stage('Validate release / Pull') {
            steps {
                script {
                    if (!(params.IMAGE_DIGEST ==~ /sha256:[a-f0-9]{64}/) || !(params.SOURCE_COMMIT ==~ /[a-f0-9]{40}/)) {
                        error('Copy IMAGE_DIGEST and SOURCE_COMMIT from the same successful CI release artifact.')
                    }
                    withEnv(['RELEASE_DIGEST=' + params.IMAGE_DIGEST, 'RELEASE_COMMIT=' + params.SOURCE_COMMIT]) {
                        if (params.PRIVATE_PACKAGE) {
                            withCredentials([usernamePassword(credentialsId: 'ghcr-read', usernameVariable: 'GHCR_USER', passwordVariable: 'GHCR_TOKEN')]) {
                                sh 'bash infrastructure/jenkins/lab-release.sh pull'
                            }
                        } else {
                            sh 'bash infrastructure/jenkins/lab-release.sh pull'
                        }
                    }
                }
            }
        }
        stage('Preflight smoke test') {
            steps {
                withEnv(['RELEASE_DIGEST=' + params.IMAGE_DIGEST, 'RELEASE_COMMIT=' + params.SOURCE_COMMIT]) {
                    sh 'bash infrastructure/jenkins/lab-release.sh preflight'
                }
            }
        }
        stage('Manual staging approval') {
            steps {
                timeout(time: 10, unit: 'MINUTES') {
                    input message: 'Deploy this exact image to the local training staging port 18080?', ok: 'Deploy training fixture'
                }
            }
        }
        stage('Deploy / smoke / rollback on failure') {
            steps {
                withEnv(['RELEASE_DIGEST=' + params.IMAGE_DIGEST, 'RELEASE_COMMIT=' + params.SOURCE_COMMIT]) {
                    sh 'bash infrastructure/jenkins/lab-release.sh deploy'
                }
            }
        }
    }
    post {
        always {
            archiveArtifacts artifacts: 'lab-release-evidence.txt', allowEmptyArchive: true
        }
        success { echo 'Training fixture deployed at http://localhost:18080. No application UC gate was run.' }
        unsuccessful { echo 'Release unsuccessful; inspect console and local staging/backup before retrying.' }
    }
}
