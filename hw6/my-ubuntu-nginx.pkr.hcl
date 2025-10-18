packer {
  required_plugins {
    yandex = {
      version = "~> 1"
      source  = "github.com/hashicorp/yandex"
    }
    ansible = {
      version = ">= 1.0.0"
      source  = "github.com/hashicorp/ansible"
    }
  }
}

source "yandex" "ubuntu-nginx" {
  folder_id           = "b1gsac205iqosrbphqnd"
  source_image_family = "ubuntu-2204-lts"
  ssh_username        = "ubuntu"
  use_ipv4_nat        = "true"
  image_description   = "my custom ubuntu with nginx"
  image_family        = "ubuntu-2204-lts"
  image_name          = "my-ubuntu-nginx"
  subnet_id           = "fl82k8nrd26calrlu2eb"
  disk_type           = "network-ssd"
  zone                = "ru-central1-d"
}

build {
  sources = ["source.yandex.ubuntu-nginx"]

  provisioner "shell" {
    inline = [
      "sudo apt-get install -y ansible"
    ]
  }

  provisioner "file" {
    source      = "ansible"
    destination = "/tmp/"
  }

  provisioner "ansible-local" {
    playbook_file = "ansible/site.yml"
  }

  provisioner "shell" {
    inline = [
      "echo 'VM will shutdown in 5 minutes...'",
      "sleep 300"
    ]
  }
}
