
job "piler" {
  datacenters = ["dc1"]
  type        = "service"

  group "piler-stack" {
    count = 1

    network {
      mode = "bridge"

      dns {
        servers = ["172.26.64.1"]
      }

      port "web" {
        static = 8081
        to     = 80
      }

      port "smtp" {
        static = 2525
        to     = 25
      }

      port "mariadb" {
        to     = 3306
      }

      port "manticore" {
        to     = 9306
      }

      port "memcached" {
        to     = 11211
      }
    }

    service {
  name         = "piler-mariadb"
  port         = "mariadb"
  address_mode = "alloc"

  check {
    name         = "MariaDB TCP check"
    type         = "tcp"
    port         = "mariadb"
    address_mode = "alloc"
    interval     = "10s"
    timeout      = "2s"
  }
}

service {
  name         = "piler-manticore"
  port         = "manticore"
  address_mode = "alloc"

  check {
    name         = "Manticore TCP check"
    type         = "tcp"
    port         = "manticore"
    address_mode = "alloc"
    interval     = "10s"
    timeout      = "2s"
  }
}

service {
  name         = "piler-memcached"
  port         = "memcached"
  address_mode = "alloc"

  check {
    name         = "Memcached TCP check"
    type         = "tcp"
    port         = "memcached"
    address_mode = "alloc"
    interval     = "10s"
    timeout      = "2s"
  }
}

service {
  name         = "piler-web"
  port         = "web"
  address_mode = "alloc"

  check {
    name     = "Piler HTTP check"
    type     = "http"
    path     = "/"
    address_mode = "alloc"
    interval = "15s"
    timeout  = "5s"
  }
}

service {
  name         = "piler-smtp"
  port         = "smtp"
  address_mode = "alloc"

  check {
    name     = "Piler SMTP TCP check"
    type     = "tcp"
    address_mode = "alloc"
    interval = "10s"
    timeout  = "2s"
  }
}

    volume "piler-mariadb" {
      type   = "host"
      source = "piler-mariadb"
    }

    volume "piler-manticore" {
      type   = "host"
      source = "piler-manticore"
    }

    volume "piler-store" {
      type   = "host"
      source = "piler-store"
    }

    volume "piler-etc" {
      type   = "host"
      source = "piler-etc"
    }

    volume "piler-mysql-config" {
      type      = "host"
      source    = "piler-mysql-config"
      read_only = true
    }

    volume "piler-manticore-config-file" {
      type      = "host"
      source    = "piler-manticore-config"
      read_only = false
    }

    task "mariadb" {
      driver = "docker"

      shutdown_delay = "5s"

      config {
        image = "mariadb:12.0.2"
      }


      env {
        MYSQL_DATABASE             = "piler"
        MYSQL_USER                 = "piler"
        MYSQL_PASSWORD             = "REDACTED"
        MYSQL_RANDOM_ROOT_PASSWORD = "yes"
      }

      volume_mount {
        volume      = "piler-mariadb"
        destination = "/var/lib/mysql"
      }

      volume_mount {
        volume      = "piler-mysql-config"
        destination = "/etc/mysql/conf.d"
        read_only   = true
      }

      resources {
        cpu    = 500
        memory = 1024
      }
    }

    task "manticore" {
      driver = "docker"

      shutdown_delay = "5s"

      config {
        image   = "manticoresearch/manticore:29.9.0"
        command = "searchd"
        args    = ["-c", "/etc/manticoresearch/manticore.conf", "--nodetach"]
      }




      volume_mount {
        volume      = "piler-manticore"
        destination = "/var/lib/manticore"
      }

      volume_mount {
        volume      = "piler-manticore-config-file"
        destination = "/etc/manticoresearch/manticore.conf"
        read_only   = false
      }

      resources {
        cpu    = 500
        memory = 768
      }
    }

    task "memcached" {
      driver = "docker"

      shutdown_delay = "5s"

      config {
        image = "memcached:1.6"
        args  = ["-m", "64"]
      }


      resources {
        cpu    = 100
        memory = 128
      }
    }

    task "piler" {
      driver = "docker"

      shutdown_delay = "5s"

      config {
        image = "sutoj/piler:1.4.9"
        ports = ["web", "smtp"]
      }



      env {
        MANTICORE_HOSTNAME = "piler-manticore.service.consul"
        MEMCACHED_HOSTNAME = "piler-memcached.service.consul"
        MYSQL_HOSTNAME     = "piler-mariadb.service.consul"
        MYSQL_DATABASE     = "piler"
        MYSQL_USER         = "piler"
        MYSQL_PASSWORD     = "REDACTED"
        PILER_HOSTNAME     = "localhost"
        RT                 = "1"
        ADMIN_USER_PASSWORD_HASH = "REDACTED"
      }

      volume_mount {
        volume      = "piler-etc"
        destination = "/etc/piler"
      }

      volume_mount {
        volume      = "piler-store"
        destination = "/var/piler/store"
      }

      resources {
        cpu    = 500
        memory = 1024
      }

      restart {
        attempts = 3
        interval = "5m"
        delay    = "15s"
        mode     = "delay"
      }
    }
  }
}
