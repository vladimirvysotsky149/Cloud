# Создание диска и виртуальной машины
resource "yandex_compute_disk" "boot_disk" {
  name     = "${var.name_prefix}-boot-disk"
  zone     = var.zone
  image_id = var.image_id
  
  type = var.instance_resources.disk.disk_type
  size = var.instance_resources.disk.disk_size
}

resource "yandex_compute_instance" "this" {
  name                      = "${var.name_prefix}-web-server"
  allow_stopping_for_update = true
  platform_id               = var.instance_resources.platform_id
  zone                      = var.zone

  resources {
    cores  = var.instance_resources.cores
    memory = var.instance_resources.memory
  }

  boot_disk {
    disk_id = yandex_compute_disk.boot_disk.id
  }

  network_interface {
    subnet_id = yandex_vpc_subnet.private.id
    nat = true
    security_group_ids = [yandex_vpc_security_group.web_sg.id]
  }

  metadata = {
    ssh-keys  = "ubuntu:${var.ssh_public_key}"
    
  }

  # Скрипт установка nginx и создания сайта
  provisioner "remote-exec" {
    inline = [
      "echo '🚀 Starting installation...'",
      "sudo apt update -y",
      "sudo apt install -y nginx curl",
      "sudo mkdir -p /var/www/html",
      "sudo chown -R www-data:www-data /var/www/html",
      "sudo chmod -R 755 /var/www/html",
      "sudo tee /var/www/html/index.html > /dev/null << 'EOF'",
      "<!DOCTYPE html>",
      "<html>",
      "<head>",
      "    <title>MyWebsite</title>",
      "    <style>",
      "        body {",
      "            font-family: Arial, sans-serif;",
      "            max-width: 800px;",
      "            margin: 0 auto;",
      "            padding: 40px;",
      "            background: linear-gradient(135deg, #667eea 0%, #764ba2 100%);",
      "            color: white;",
      "            text-align: center;",
      "        }",
      "        h1 { font-size: 2.5em; }",
      "        .container {",
      "            background: rgba(255, 255, 255, 0.1);",
      "            padding: 40px;",
      "            border-radius: 15px;",
      "            backdrop-filter: blur(10px);",
      "        }",
      "    </style>",
      "</head>",
      "<body>",
      "    <div class='container'>",
      "        <h1>Website running!</h1>",
      "        <p>See you soon</p>",
      "    </div>",
      "</body>",
      "</html>",
      "EOF",
      # Запускаем nginx
      "sudo systemctl enable nginx",
      "sudo systemctl start nginx",
      "echo 'Nginx installed and started'"
    ]

    connection {
      type        = "ssh"
      user        = "ubuntu"
      private_key = file("${var.ssh_private_key_path}")
      host        = self.network_interface.0.nat_ip_address
      timeout     = "10m"
    }
  }
}

# Создание VPC и подсети
resource "yandex_vpc_network" "this" {
  name = "${var.name_prefix}-private"
}

resource "yandex_vpc_subnet" "private" {
  name           = keys(var.subnets)[0]
  zone           = var.zone
  v4_cidr_blocks = var.subnets[keys(var.subnets)[0]]
  network_id     = yandex_vpc_network.this.id
}

resource "yandex_vpc_security_group" "web_sg" {
  name        = "web-security-group"
  network_id  = yandex_vpc_network.this.id

  ingress {
    protocol       = "TCP"
    description    = "HTTP"
    port           = 80
    v4_cidr_blocks = ["0.0.0.0/0"]
  }

  ingress {
    protocol       = "TCP"
    description    = "HTTPS"
    port           = 443
    v4_cidr_blocks = ["0.0.0.0/0"]
  }

  ingress {
    protocol       = "TCP"
    description    = "SSH"
    port           = 22
    v4_cidr_blocks = ["0.0.0.0/0"]
  }

  egress {
    protocol       = "ANY"
    description    = "Outgoing traffic"
    v4_cidr_blocks = ["0.0.0.0/0"]
  }
}

# Создание Yandex Managed Service for YDB
resource "yandex_ydb_database_serverless" "this" {
  name        = "${var.name_prefix}-ydb-serverless"
  location_id = "ru-central1"
}

# Создание сервисного аккаунта 
resource "yandex_iam_service_account" "bucket" {
  name = "${var.name_prefix}-bucket-sa"
}

# Назначение роли сервисному аккаунту
resource "yandex_resourcemanager_folder_iam_member" "storage_editor" {
  folder_id = var.folder_id
  role      = "storage.editor"
  member    = "serviceAccount:${yandex_iam_service_account.bucket.id}"
}

# Создание статического ключа доступа
resource "yandex_iam_service_account_static_access_key" "this" {
  service_account_id = yandex_iam_service_account.bucket.id
  description        = "static access key for object storage"
}

# Создание бакета 
resource "yandex_storage_bucket" "this" {
  bucket     = "${var.name_prefix}-terraform-bucket-${random_string.bucket_name.result}"
  access_key = yandex_iam_service_account_static_access_key.this.access_key
  secret_key = yandex_iam_service_account_static_access_key.this.secret_key
  
  depends_on = [ yandex_resourcemanager_folder_iam_member.storage_editor ]
}

resource "random_string" "bucket_name" {
  length  = 8
  special = false
  upper   = false
}