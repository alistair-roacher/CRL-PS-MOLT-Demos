# 📦 Postgres to CockroachDB Migration of Replicated Order Pipeline Demo


This project demonstrates a full Oracle → CockroachDB replication pipeline using [`molt`](https://github.com/cockroachdb/molt), with ongoing logical replication of order data.  Many thanks to David Lukens for the basic framework and Arun Sankaranarayanan for help with failback replication.

---

## 📁 Project Directories
<pre>
+---------------------------|--------------------------------------------------------------------------------------------------------------------+
| Directory                 | Description                                                                                                        |
+---------------------------+--------------------------------------------------------------------------------------------------------------------+
| `certs`                   | Initially empty. Not currently used. May be used in the future to store certs to be accessed by containers.        |
| `crdb-app-build`          | Dockerfile and assets required to build the order-crdb-app custom image (used to generate load against the target) |
| `molt-bucket`             | Initially empty. Not currently used. May be used in the future to store files to be shared between containers      |
| `molt-build`              | Dockerfile and assets required to build the molt-oracle custom image (used to run molt and replicator binaries)    |
| `molt-local`              | Provided to give the option of running molt and replicator locally on the host                                     |
| `ora-app-build`           | Dockerfile and assets required to build the order-ora-app custom image (used to generate load against the source)  |
| `script-files`            | Shell scripts for setting up and clearing down the container environment for MOLT testing                          |
| `sql-files`               | SQL scripts for setting up the source and target environments and craeting the schemas                             |
+---------------------------|--------------------------------------------------------------------------------------------------------------------+
</pre>
## 🚀 Quick Start

### 1. 🛠 Prerequisites

Make sure you have the following installed:

- 🐘 `podman`, `docker` or some other way of running containers

> 💡 Comment/uncomment the `export DOCKER=xxxxx` lines in `full_pipeline.sh` and/or set the appropriate value in your shell

---

### 2. 🔄 Run the Full Pipeline

```bash
chmod +x full_pipeline.sh
./full_pipeline.sh
```
<pre>
The script will:

🛠 Run script `00_prereqs.sh` to build the custom images and create a Docker/Podman network and volumns
🛠 Run script `01_prep_source.sh` to start and setup the Oracle source instance, create the source schema and populate it with some data
🛠 Run script `02_prep_target.sh` to start and setup the CockroachDB target cluster
🛠 Run script `03_start_molt.sh` to start the Oracle-compatible molt container

👀 Check connectivity to source and target
👀 Check that source row counts are increasing (using `count_orders.sql`)
🚀 Run the bulk copy using `run_molt_fetch.sh`
🚀 Capture the cdc info from the fetch logfile 
👀 Run MOLT Verify using `run_molt_verify.sh` - there should still be missing rows in the target (due to the application inserting new rows in the source)
🚀 Kick off the ongoing replication with `run_replicator_oraclelogminer.sh`
👀 Check that the row count is now increasing in both source and target
👀 Run MOLT Verify again - once the replication has caught up you should only see 1-3 missing rows (rows that haven't yet been replicated from source to target)
🛑 Kill off the oracle application container (ora-app)

⚠️ -- Short Outage Starts --
🛑 Stop replicator forward replication using `kill_replicator.sh`
👀 Run MOLT Verify again - the source and target should now (finally) be identical
🚀 Start failback replication with run_replicator_failback.sh and create_cdc.sql
🛠 Start the application against the target - on the host - using `04_start_crdb_app.sh`
⚠️ -- Short Outage Ends --

👀 Check that the row count is similar (and increasing) in both source and target
👀 One final MOLT Verify - are the source and target still (almost) identical? If not why not? Hint: what are those pesky Oracle triggers doing?

The script will pause at each step and wait for you to press [Enter] to continue. Use this time to inspect output, logs, or states.
</pre>

### 3. 🧪 Perform your own experiments

<pre>
🚀 Try running some or all or the workflow manually - using the scripts provided
🚀 What additional step is missing in the short outage? Hint: one of the SQL scripts on the MOLT container needs to be run 
🚀 Should there be sequences in the target schema? What are the alternatives? Try one or more of them out.
</pre>

### 4. 🧹 Reset the environment

```bash
./full_pipeline.sh --reset
```

🧹 Clean up Docker containers, custom images network and volumes 
🧹 Remove logsfiles, data, certs, etc.
