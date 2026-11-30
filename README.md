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
```

### 2. Prepare the host-volume directories

Create the directories referenced by your Nomad client host-volume configuration. For the example paths used in `nomad/client-host-volumes.hcl`:

```bash
sudo mkdir -p /home/kwamzzy/piler-data/{mariadb,manticore,store,etc,mysql-config,manticore-config-file}
```

Set ownership and permissions according to the Nomad client user, container requirements, and your security policy. Do not blindly apply broad permissions such as `chmod 777`.

### 3. Obtain and prepare the configuration files

The repository includes supporting configuration files under `config/`:

- `config/mariadb/piler.cnf` — MariaDB configuration.
- `config/manticore/manticore.conf` — Manticore search configuration.
- `config/piler-recipient-processing.conf` — Piler recipient-processing configuration.

Prepare the host configuration directories:

```bash
sudo mkdir -p /home/kwamzzy/piler-data/mysql-config
sudo mkdir -p /home/kwamzzy/piler-data/manticore-config-file
```

Copy the service configuration files to their corresponding host locations:

```bash
sudo cp config/mariadb/piler.cnf /home/kwamzzy/piler-data/mysql-config/
sudo cp config/manticore/manticore.conf /home/kwamzzy/piler-data/manticore-config-file/
```

Ensure the files have appropriate ownership and permissions for their respective containers. The MariaDB configuration directory is mounted read-only, while the Manticore configuration file is provided through its dedicated host volume.

Review `config/piler-recipient-processing.conf` and follow the corresponding application configuration instructions before enabling it.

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

### Nomad Client Configuration and Persistent Host Volumes

Nomad host volumes are configured on the client node using `nomad/client-host-volumes.hcl`. The configuration defines six host volumes used by the Piler deployment.

| Nomad Host Volume | Host Path | Purpose |
|---|---|---|
| `piler-mariadb` | `/home/kwamzzy/piler-data/mariadb` | Persistent MariaDB database storage |
| `piler-manticore` | `/home/kwamzzy/piler-data/manticore` | Persistent Manticore index data |
| `piler-store` | `/home/kwamzzy/piler-data/store` | Archived email storage |
| `piler-etc` | `/home/kwamzzy/piler-data/etc` | Piler application configuration |
| `piler-mysql-config` | `/home/kwamzzy/piler-data/mysql-config` | MariaDB configuration files (read-only volume) |
| `piler-manticore-config` | `/home/kwamzzy/piler-data/manticore-config-file/manticore.conf` | Manticore configuration file |

The host directories and configuration files must exist on the Nomad client before the job is scheduled. These volumes allow the services to retain data and use host-managed configurations independently of their container lifecycle.

#### Configuration References

Sanitized configuration references are provided in the repository:

- `config/mariadb/piler.cnf` – MariaDB performance and storage-related settings.
- `config/manticore/manticore.conf` – Manticore real-time indexes, search fields, attributes and search daemon settings.
- `config/piler-recipient-processing.conf` – Piler recipient address indexing configuration.

The reference files document the configuration used in the lab. The live configurations are maintained on the Nomad client and mounted into their respective tasks.

#### Preparing the Configuration on a Nomad Client

1. Create the required host directories under `/home/kwamzzy/piler-data/`.
2. Place the appropriate configuration files in the configuration directories.
3. Configure the Nomad client host volumes in `nomad/client-host-volumes.hcl`.
4. Ensure the paths match the host volume definitions referenced in `nomad/piler.nomad.hcl`.
5. Start or restart the Nomad client so it loads the host volume configuration.
6. Deploy the Piler job and verify that the allocated tasks are running.

The deployment uses persistent host storage for database files, archived emails, search indexes and application configuration. Sensitive configuration files, private keys, certificates and database contents are not included in the repository.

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

The final test search result displayed the sender, subject, and recipient address. Recipient address processing was enabled in the persistent Piler configuration (process_rcpt_to_addresses=1), and the final ingestion and search screenshots document the successful test.

External mail-server delivery was not tested.

### Recipient Address Indexing Fix

The recipient column in the Piler search results was initially empty. This was
resolved by enabling recipient address processing in the persistent Piler
configuration (`/home/kwamzzy/piler-data/etc/piler.conf`):

```ini
process_rcpt_to_addresses=1
syslog_recipients=0
```

A sanitized configuration reference is included in
`config/piler-recipient-processing.conf`.

To apply this change in the lab environment:

1. Edit `/home/kwamzzy/piler-data/etc/piler.conf` on the Nomad client.
2. Set `process_rcpt_to_addresses=1`.
3. Keep `syslog_recipients=0`.
4. Restart or redeploy the Piler Nomad job to reload the configuration.
5. Send a test email and verify that the recipient is displayed in the search results.

The live configuration is stored on the host and mounted into the Piler task.
The repository contains a sanitized reference, not the complete live
configuration.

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
