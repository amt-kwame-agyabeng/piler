# Piler Email Archive Deployment on HashiCorp Nomad

A standalone deployment of **Piler**, an open-source email archiving application, using HashiCorp Nomad, Consul, Docker, MariaDB, Manticore Search and Memcached.

This project adapts Piler's multi-service architecture into a Nomad deployment. It demonstrates service orchestration, service discovery, persistent storage, health monitoring, SMTP ingestion and email search using synthetic test messages.

> **Lab environment:** This is a standalone test deployment. Only synthetic test emails were used. It is not configured to archive real company email.

## Project Objectives

- Deploy Piler and its dependencies as a single Nomad job.
- Run MariaDB, Manticore, Memcached and Piler as separate tasks.
- Use Consul for service registration, health checks and DNS-based discovery.
- Avoid hardcoded container IP addresses for service communication.
- Configure persistent storage for archived email, database data, search indexes and application configuration.
- Verify application recovery following a Nomad allocation restart.
- Test email ingestion and search through the Piler web interface.
- Document the security and operational requirements for production use.

## Architecture

The deployment consists of four application tasks running within a single Nomad task group.

| Service | Responsibility | Port(s) |
|---|---|---|
| MariaDB | Stores relational data, email metadata and application information | 3306 (internal) |
| Manticore Search | Full-text indexing and email search | 9306, 9307 (internal) |
| Memcached | Application caching | 11211 (internal) |
| Piler | SMTP ingestion and web interface | 25 (SMTP), 80 (HTTP) |

### Deployment Design

The deployment runs MariaDB, Manticore Search, Memcached and Piler as four separate tasks within one `piler-stack` Nomad task group.

The services are separated because each has a distinct responsibility and operational requirement. MariaDB stores structured application data and email metadata; Manticore maintains the full-text search indexes; Memcached provides temporary application caching; and Piler handles SMTP ingestion and the web interface. Keeping them as separate tasks allows Nomad to manage their lifecycle, resource allocation and health independently while keeping them together in one deployment.

The tasks share the allocation network namespace in this standalone deployment. Internal communication uses Consul service discovery rather than hardcoded container IP addresses.

The deployment provides:

- Centralized workload management through Nomad.
- Service registration and health checks through Consul.
- DNS-based internal service discovery.
- Persistent host storage for application data and configuration.
- Independent task management within a single Nomad job.
- Recovery verification following an allocation restart.

### Service Discovery

Consul registers the following services:

- `piler-mariadb`
- `piler-manticore`
- `piler-memcached`
- `piler-web`
- `piler-smtp`

Internal service discovery uses Consul DNS names instead of hardcoded container IPs.

Examples:

```text
piler-mariadb.service.consul
piler-manticore.service.consul
piler-memcached.service.consul
```

DNS resolution was tested from within the Piler task.

## Technology Stack

- **HashiCorp Nomad:** Container workload orchestration.
- **HashiCorp Consul:** Service discovery and health checks.
- **Docker:** Container runtime.
- **Piler:** Email archiving application.
- **MariaDB:** Relational database.
- **Manticore Search:** Full-text search engine.
- **Memcached:** In-memory cache.
- **WSL Ubuntu:** Local lab environment.

## Repository Structure

```text
piler/
├── docs/
│   └── services.md
├── nomad/
├── screenshots/
├── README.md
└── ...
```

The `nomad/` directory contains the deployment configuration, `docs/` contains supporting documentation, and `screenshots/` contains deployment and verification evidence.

## Reproducing the Deployment

The deployment was developed and tested using WSL2 Ubuntu. The paths and DNS settings below describe the lab environment. Adapt them to the Nomad client where you intend to run the job.

### 1. Clone the repository

```bash
git clone https://github.com/<your-username>/<your-repository>.git
cd piler

### 2. Prepare the host-volume directories

Create the directories referenced by your Nomad client host-volume configuration. For the example paths used in `nomad/client-host-volumes.hcl`:

```bash
sudo mkdir -p /opt/nomad-volumes/piler/{mariadb,manticore,store,etc,mysql-config,manticore-config-file}
```

Set ownership and permissions according to the Nomad client user, container requirements, and your security policy. Do not blindly apply broad permissions such as `chmod 777`.

### 3. Obtain and prepare the configuration files

The host-volume configuration expects these configuration files/directories to be available on the Nomad client host:

- **MariaDB configuration:** place the required MariaDB configuration file(s) in `/opt/nomad-volumes/piler/mysql-config/`. This directory is mounted read-only into the MariaDB task at `/etc/mysql/conf.d`.
- **Manticore configuration:** prepare `manticore.conf` and place it at `/opt/nomad-volumes/piler/manticore-config-file/manticore.conf`. This file is mounted into the Manticore task at `/etc/manticoresearch/manticore.conf`.

Use the configuration templates or instructions supplied by the upstream Piler project and the selected container images. Review and adapt them to the deployment, especially service connectivity, storage paths, permissions, and security. The project repository's `nomad/` directory contains the Nomad job and host-volume examples; it does not necessarily contain the upstream service configuration files themselves.

The following data/configuration paths are also mounted by the job:

- `/opt/nomad-volumes/piler/mariadb` — MariaDB data
- `/opt/nomad-volumes/piler/manticore` — Manticore data/indexes
- `/opt/nomad-volumes/piler/store` — Piler archive storage
- `/opt/nomad-volumes/piler/etc` — Piler configuration persistence

### 4. Configure the Nomad client and Consul

1. Adapt `nomad/client-host-volumes.hcl` for the actual paths on your Nomad client and the Consul agent address reachable from that client.
2. Add or merge the host-volume declarations into the Nomad client configuration. Host volumes must be declared on the client node where the job is scheduled.
3. Configure Consul connectivity according to your environment. The example address in the sanitized file is a placeholder.
4. Reload or restart the Nomad client as appropriate for your configuration changes, and confirm the client is healthy and the host volumes are registered.

Consult the official Nomad host-volume and client configuration documentation for the syntax and configuration procedure: https://developer.hashicorp.com/nomad/docs/configuration

### 5. Review and deploy the Nomad job

Review `nomad/piler.nomad.hcl` and update environment-specific values, including the DNS configuration, ports, image versions, host-volume references, and credentials. Do not commit real passwords, password hashes, API keys, or tokens.

Validate and deploy the job using Nomad:

```bash
nomad job validate nomad/piler.nomad.hcl
nomad job run nomad/piler.nomad.hcl
```

Verify the job and allocation status:

```bash
nomad job status piler
nomad alloc status <allocation-id>
```

Then verify Consul service registration and health, access the Piler web interface, and perform an ingestion/search test using a synthetic message.

## Deployment and Verification

The deployment was verified through the following tests:

- Nomad job validation.
- Nomad allocation and task status.
- Consul service registration.
- Consul health checks.
- Consul DNS resolution from the Piler task.
- Piler web interface accessibility.
- SMTP email ingestion.
- Database metadata verification.
- Email search through the Piler web interface.
- Persistence verification after a Nomad allocation restart.

## Persistent Storage

Host-backed persistent volumes were configured for the application data.

| Component | Storage purpose |
|---|---|
| MariaDB | Database files |
| Manticore | Search indexes |
| Piler | Archived email data |
| Piler configuration | Application configuration |

Persistence was verified after restarting the Nomad allocation. Previously archived test messages remained available.

This test confirms persistence across the tested allocation restart. It does not demonstrate recovery from host or disk failure.

## Email Ingestion Test

A synthetic email was sent directly to the Piler SMTP service within the local Nomad environment.

The test verified:

1. SMTP acceptance.
2. Successful processing by Piler.
3. Archive storage confirmation in the mail-processing log.
4. Metadata storage in MariaDB.
5. Visibility and searchability through the Piler administrator interface.

The final test email was archived and appeared in the administrator search results.

The sender and subject were displayed correctly. The recipient column was blank for the final test, and the corresponding recipient association was not present in the database. This remains an issue to investigate.

External mail-server delivery was not tested.

## Screenshots and Evidence

Screenshots documenting the deployment, service discovery, persistence and email-ingestion tests are stored in the `screenshots/` directory.

### Nomad Deployment

**Job validation**

![Job validation](screenshots/job-validation.png)

**Nomad client status**

![Nomad client status](screenshots/Nomad-agent-client%20status.png)

**Nomad job status**

![Nomad job status](screenshots/nomad-job-status.png)

**Running allocation tasks**

![Running allocation tasks](screenshots/allocation-tasks-running.png)

**Deployment success**

![Deployment success](screenshots/Piler-Nomad-Deployment-Success.png)

### Persistent Storage and Restart

**Host volume configuration**

![Host volumes](screenshots/Host-volumes.png)

**Allocation restart**

![Allocation restart](screenshots/allocation-restart.png)

**Persistence after restart**

![Persistence after restart](screenshots/persistence-after-restart.png)

### Consul Service Discovery and Health

**Registered Consul services**

![Consul services](screenshots/consul-services.png)

**Consul health checks**

![Consul health checks](screenshots/consul-health-checks.png)

**Services after restart**

![Services after restart](screenshots/services-after-restart.png)

### Piler Web Interface

**Piler login page**

![Piler login page](screenshots/piler-login-page.png)

**Successful administrator login**

![Admin login](screenshots/piler-admin-login-success.png)

**Archived email**

![Archived email](screenshots/archived-files.png)

**Email search**

![Piler search](screenshots/piler-search-success.png)

### Final Email Ingestion Verification

**Mail-processing log**

![Final ingestion log](screenshots/piler-final-ingestion-log.png)

**Database record**

![Final database record](screenshots/piler-final-database-record.png)

**Final search result**

![Final search result](screenshots/piler-final-search-result.png)

## Production Readiness Considerations

This deployment is a proof of concept. Before archiving real company email, additional configuration and operational controls would be required.

### DNS and Mail Routing

- Configure the archive hostname and relevant DNS records.
- Configure mail-server journaling or forwarding to the archive.
- Restrict SMTP access to authorized mail servers.
- Validate mail routing and delivery.

### TLS

- Configure HTTPS for the Piler web interface.
- Configure SMTP STARTTLS.
- Use trusted certificates.
- Restrict internal service exposure.

### Retention

- Define retention periods based on legal, regulatory and organizational requirements.
- Configure and test retention rules.
- Account for litigation holds and secure deletion requirements.

### Access Control

- Configure individual user accounts.
- Enforce strong authentication.
- Apply role-based permissions.
- Restrict administrative access.
- Review audit logging and access monitoring.

### Backups and Disaster Recovery

Backups must cover:

- MariaDB database data.
- Archived email data.
- Application configuration.
- Encryption keys.
- Relevant search data and deployment configuration.

Backups should be stored separately from the primary deployment and protected against unauthorized access.

A full backup-and-restore test was not completed in this project. A recovery test using a clean environment, restored database, archived data and configuration remains outstanding.

### Security

- Store credentials securely.
- Avoid committing secrets to source control.
- Restrict public access to internal services.
- Monitor disk space and application health.
- Keep container images and host systems updated.
- Establish monitoring, backup and disaster-recovery procedures.

## License

Piler Open Source Edition is licensed under the GNU General Public License version 3 (GPL-3.0).

The license permits internal use. Internal use alone does not require publishing source code. Distribution of modified or redistributed copies is subject to the applicable GPLv3 obligations.

License: https://github.com/jsuto/piler/blob/master/LICENSE

Upstream project: https://www.mailpiler.org/

## Project Outcome

The standalone Piler deployment was successfully implemented and tested in a local Nomad and Consul environment.

The project demonstrated:

- Deployment of four services within one Nomad job.
- Consul service discovery and health checks.
- Persistent host storage.
- Recovery following an allocation restart.
- SMTP ingestion of synthetic test email.
- Database metadata verification.
- Email search through the Piler web interface.

External mail-server integration and full backup-and-restore testing remain outstanding before this deployment could be considered suitable for real company email.
