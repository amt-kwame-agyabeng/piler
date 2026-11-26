
consul {
  address = "CONSUL_AGENT_IP:8500"
}

client {
  host_volume "piler-mariadb" {
    path      = "/home/kwamzzy/piler-data/mariadb"
    read_only = false
  }

  host_volume "piler-manticore" {
    path      = "/home/kwamzzy/piler-data/manticore"
    read_only = false
  }

  host_volume "piler-store" {
    path      = "/home/kwamzzy/piler-data/store"
    read_only = false
  }

  host_volume "piler-etc" {
    path      = "/home/kwamzzy/piler-data/etc"
    read_only = false
  }

  host_volume "piler-mysql-config" {
    path      = "/home/kwamzzy/piler-data/mysql-config"
    read_only = true
  }

  host_volume "piler-manticore-config" {
    path      = "/home/kwamzzy/piler-data/manticore-config-file/manticore.conf"
    read_only = false
  }
}
