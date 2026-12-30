pipeline {
  agent any

  parameters {
    booleanParam(name: 'DESTROY', defaultValue: false, description: 'Tick to DESTROY the DEV infrastructure (needs approval)')
  }

  triggers {
    githubPush()
    pollSCM('H/5 * * * *') // fallback if webhook cannot reach Jenkins
  }

  options { timestamps() }

  environment {
    AWS_DEFAULT_REGION = 'ap-southeast-2'
    TF_IN_AUTOMATION   = 'true'
    TF_VAR_db_password = credentials('db-password')   // Jenkins "Secret text"
  }

  stages {
    stage('Checkout') {
      steps { checkout scm }
    }

    stage('Format & Validate') {
      steps {
        sh 'terraform fmt -check -recursive'
        dir('envs/dev') {
          sh 'terraform init -backend=false -input=false'
          sh 'terraform validate'
        }
      }
    }

    stage('Init (S3 backend)') {
      steps {
        dir('envs/dev') {
          sh 'terraform init -reconfigure -input=false -backend-config=backend.hcl'
        }
      }
    }

    stage('Plan') {
      when { expression { !params.DESTROY } }
      steps {
        dir('envs/dev') {
          sh 'terraform plan -input=false -var-file=dev.tfvars -out=tfplan'
          sh 'terraform show -no-color tfplan > tfplan.txt'
        }
        archiveArtifacts artifacts: 'envs/dev/tfplan.txt', fingerprint: true
      }
    }

    stage('Approval') {
      steps {
        script {
          def msg = params.DESTROY ? 'DESTROY all DEV infrastructure?' : 'Apply this plan to DEV?'
          input message: msg, ok: 'Yes, proceed'
        }
      }
    }

    stage('Apply') {
      when { expression { !params.DESTROY } }
      steps {
        dir('envs/dev') { sh 'terraform apply -input=false tfplan' }
      }
    }

    stage('Destroy') {
      when { expression { params.DESTROY } }
      steps {
        dir('envs/dev') { sh 'terraform destroy -input=false -auto-approve -var-file=dev.tfvars' }
      }
    }

    stage('Publish outputs') {
      when { expression { !params.DESTROY } }
      steps {
        dir('envs/dev') {
          sh 'terraform output | tee outputs.txt'
        }
        archiveArtifacts artifacts: 'envs/dev/outputs.txt'
      }
    }
  }

  post {
    success { echo 'Terraform pipeline: SUCCESS' }
    failure { echo 'Terraform pipeline: FAILURE' }
    always  { echo 'Done.' }
  }
}
