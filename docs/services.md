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
| Piler | SMTP ingestion and web interface | 25 (container SMTP), 80 (container HTTP) |

### Deployment Design

The deployment runs MariaDB, Manticore Search, Memcached and Piler as four separate tasks within one `piler-stack` Nomad task group.

The services are separated because each has a distinct responsibility and operational requirement. MariaDB stores structured application data and email metadata; Manticore maintains the full-text search indexes; Memcached provides temporary application caching; and Piler handles SMTP ingestion and the web interface.

Keeping them as separate tasks allows Nomad to manage their lifecycle, resource allocation and health independently while keeping them together in one deployment.

The tasks share the allocation network namespace in this standalone deployment. Internal communication uses Consul service discovery rather than hardcoded container IP addresses.

This design provides:

- Separation of service responsibilities.
- Centralized job management through Nomad.
- Service discovery through Consul.
- Health monitoring through Consul checks.
- Persistent host storage for application data.
- Independent task management within a single Nomad job.
- Simplified management of the standalone deployment.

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

The WSL2 lab uses `172.26.64.1` as its DNS resolver, forwarding Consul DNS queries to port `8600`.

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
│   ├── imap-daemon-proposal.md
│   └── services.md
├── nomad/
│   ├── client-host-volumes.hcl
│   └── piler.nomad.hcl
├── screenshots/
├── README.md
└── ...
```

The `nomad/` directory contains the deployment configuration, `docs/` contains supporting documentation, and `screenshots/` contains deployment and verification evidence.

## Reproducing the Deployment

The deployment was developed and tested using WSL2 Ubuntu. The paths and DNS settings below describe the lab environment. Adapt them to your own Nomad client before reproducing the deployment.

### 1. Clone the Repository

```bash
git clone https://github.com/<your-username>/<your-repository>.git
cd piler
```

### 2. Prepare the Host-Volume Directories

The lab uses the following host directory structure:

```text
/home/kwamzzy/piler-data/
├── mariadb/
├── manticore/
├── store/
├── etc/
├── mysql-config/
└── manticore-config-file/
    └── manticore.conf
```

Create the directories on the Nomad client:

```bash
sudo mkdir -p /home/kwamzzy/piler-data/{mariadb,manticore,store,etc,mysql-config,manticore-config-file}
```

The directories provide persistent storage for the database, search indexes, archived messages and application configuration.

Set ownership and permissions according to the Nomad client user, container requirements and your security policy. Do not blindly apply broad permissions such as `chmod 777`.

### 3. Obtain and Prepare the Configuration Files

The deployment uses the following host-side configuration files:

| Configuration file | Purpose |
|---|---|
| `/home/kwamzzy/piler-data/mysql-config/piler.cnf` | MariaDB configuration |
| `/home/kwamzzy/piler-data/manticore-config-file/manticore.conf` | Manticore Search configuration |
| `/home/kwamzzy/piler-data/etc/piler.conf` | Piler application configuration |
| `/home/kwamzzy/piler-data/etc/config-site.php` | Piler site-specific PHP configuration |

Additional supporting files in the Piler configuration directory include:

- `config-site.dist.php`
- `piler-nginx.conf`

These files are prepared on the Nomad client and mounted into their respective containers through the host-volume declarations and Nomad job configuration.

The repository contains the Nomad deployment and host-volume configuration examples. It does not include the contents of the live configuration files because they contain environment-specific settings and may contain sensitive information.

For a fresh deployment:

1. Obtain the appropriate configuration templates from the upstream Piler project and the selected container images.
2. Create the required configuration files in the locations listed above.
3. Configure database connectivity, service discovery, storage locations and other environment-specific settings.
4. Review file ownership and permissions before starting the job.
5. Keep passwords, password hashes, API keys and tokens out of source control.

### 4. Configure the Nomad Client and Consul

Review `nomad/client-host-volumes.hcl`. It declares the persistent host volumes used by the job:

- `piler-mariadb`
- `piler-manticore`
- `piler-store`
- `piler-etc`
- `piler-mysql-config`
- `piler-manticore-config`

The lab uses the following host paths:

```text
/home/kwamzzy/piler-data/mariadb
/home/kwamzzy/piler-data/manticore
/home/kwamzzy/piler-data/store
/home/kwamzzy/piler-data/etc
/home/kwamzzy/piler-data/mysql-config
/home/kwamzzy/piler-data/manticore-config-file/manticore.conf
```

The paths must exist on the Nomad client where the job is scheduled.

1. Adapt `nomad/client-host-volumes.hcl` for the actual paths on your Nomad client.
2. Add or merge the host-volume declarations into the Nomad client configuration.
3. Configure the Consul agent address reachable from the Nomad client.
4. Reload or restart the Nomad client as appropriate for your configuration changes.
5. Confirm that the client is healthy and the host volumes are registered.

**Important:** The `CONSUL_AGENT_IP:8500` value in the example host-volume configuration is a placeholder. Replace it with the reachable Consul agent address before using the configuration on another client.

The WSL2 lab uses `172.26.64.1` as its allocation DNS resolver. Consul DNS queries are forwarded to `172.26.64.1:8600`.

The DNS forwarding configuration is maintained in:

```text
/etc/dnsmasq.d/consul.conf
```

The DNS resolver and host paths are specific to this lab environment and may need to be changed when reproducing the deployment elsewhere.

Consult the official Nomad client configuration documentation:

https://developer.hashicorp.com/nomad/docs/configuration

### 5. Review and Deploy the Nomad Job

Review `nomad/piler.nomad.hcl` and update environment-specific values, including:

- DNS configuration.
- Network ports.
- Container image versions.
- Host-volume references.
- Resource allocations.
- Database credentials and other secrets.

The lab publishes the following host ports:

| Service | Container port | Host port | Purpose |
|---|---:|---:|---|
| Piler web interface | 80 | 8081 | HTTP access |
| Piler SMTP | 25 | 2525 | Email ingestion |

MariaDB, Manticore and Memcached use internal service ports and are not intended to be publicly exposed.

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

The web interface is accessible at:

```text
http://<nomad-client-address>:8081
```

Use SMTP port `2525` on the Nomad client for the test ingestion workflow.

## Deployment and Verification

The deployment was verified through the following tests:

- Nomad job validation.
- Nomad allocation and task status.
- Consul service registration.
- Consul health checks.
- Consul DNS resolution from the Piler task.
- Piler web interface accessibility.
- Administrator login.
- SMTP email ingestion.
- Database metadata verification.
- Recipient indexing verification.
- Email search through the Piler web interface.
- Persistence verification after a Nomad allocation restart.

## Persistent Storage

Host-backed persistent volumes were configured for the application data.

| Component | Storage purpose | Host path |
|---|---|---|
| MariaDB | Database files | `/home/kwamzzy/piler-data/mariadb` |
| Manticore | Search indexes | `/home/kwamzzy/piler-data/manticore` |
| Piler | Archived email data | `/home/kwamzzy/piler-data/store` |
| Piler configuration | Application configuration | `/home/kwamzzy/piler-data/etc` |
| MariaDB configuration | Database configuration | `/home/kwamzzy/piler-data/mysql-config` |
| Manticore configuration | Search engine configuration | `/home/kwamzzy/piler-data/manticore-config-file/manticore.conf` |

Memcached does not require persistent storage because its cache data can be recreated.

Persistence was verified after restarting the Nomad allocation. Previously archived test messages remained available.

This test confirms persistence across the tested allocation restart. It does not demonstrate recovery from host or disk failure.

## Email Ingestion Test

A synthetic email was sent directly to the Piler SMTP service within the local Nomad environment.

The final verification used:

| Field | Test value |
|---|---|
| Sender | `devops@test.local` |
| Recipient | `archive@test.local` |
| Subject | `PILER-FINAL-20261127` |
| SMTP host | `127.0.0.1` |
| SMTP port | `2525` |

The test verified:

1. SMTP acceptance.
2. Successful processing by Piler.
3. Archive storage confirmation in the mail-processing log.
4. Metadata storage verification.
5. Recipient indexing.
6. Visibility and searchability through the Piler administrator interface.

The final test email was successfully archived and appeared in the administrator search results. The recipient was indexed and displayed in the search results.

The ingestion log and database evidence were captured as part of the final verification.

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

**Final mail-processing log**

![Final ingestion log](screenshots/piler-final-ingestion-log.png)

**Final database record**

![Final database record](screenshots/piler-final-database-record.png)

**Final search result showing the indexed recipient**

![Final search result](screenshots/piler-final-search-result.png)

The final evidence demonstrates successful ingestion, storage, recipient indexing and retrieval of the synthetic test email.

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
- Recipient indexing.
- Email search through the Piler web interface.

External mail-server integration and full backup-and-restore testing remain outstanding before this deployment could be considered suitable for real company email.