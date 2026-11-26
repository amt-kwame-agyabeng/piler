# Piler Service Research

## MariaDB

MariaDB is Piler's relational database backend. It stores structured application data, including metadata associated with archived emails, user information and other records used by Piler.

- **Image:** `mariadb:12.0.2`
- **Database:** `piler`
- **Storage path:** `/var/lib/mysql`
- **Port:** 3306 (internal)
- **Persistence:** Required

The database requires persistent storage to ensure that its data survives Nomad job restarts and rescheduling. The upstream configuration also provides InnoDB tuning through `piler.cnf`.

## Manticore Search

Manticore is the search engine used by Piler to index and retrieve archived email content and related records.

- **Image:** `manticoresearch/manticore:29.9.0`
- **Storage path:** `/var/lib/manticore`
- **Ports:** 9306, 9307 and 9312 (configured listeners)
- **Persistence:** Required

Manticore maintains real-time indexes for email, tags, notes and audit-related data. Its index data must persist to ensure search functionality survives restarts.

It should only be accessible internally by Piler and authorized infrastructure administrators.

## Memcached

Memcached is an in-memory caching service used by Piler to improve application performance.

- **Image:** `memcached`
- **Memory allocation:** 64 MB
- **Port:** 11211 (internal)
- **Persistence:** Not required

Cache data is temporary and can be recreated when the service restarts. Memcached should not be publicly exposed.

## Piler

Piler is the main email archiving application. It receives email through SMTP, archives email messages, indexes them through Manticore, stores application metadata in MariaDB and provides a web interface for searching and retrieving archived messages.

- **Image:** `sutoj/piler:1.4.9`
- **SMTP port:** 25
- **HTTP port:** 80
- **Configuration storage:** `/etc/piler`
- **Mail storage:** `/var/piler/store`
- **Persistence:** Configuration and archived mail must persist

SMTP port 25 is used to receive email for archiving. HTTP port 80 provides access to the Piler web interface.

Both ports must be restricted appropriately. SMTP must not become an unrestricted relay, and the web interface must not be exposed without adequate access control and encryption.

## Service Discovery

The Nomad deployment will use Nomad and Consul service discovery rather than hardcoded IP addresses.

Piler will connect to MariaDB, Manticore and Memcached using service names and registered service endpoints.

## Storage Summary

| Service | Persistent storage |
|---|---|
| MariaDB | Required |
| Manticore | Required |
| Piler | Required |
| Memcached | Not required |

This deployment is intended for testing with test email only. It is not intended to archive real company mail.
