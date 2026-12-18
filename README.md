# PundIt deployment

Infrastructure for the PundIt backend: Terraform creates an EC2 server on AWS (Academy Learner Lab) 
that clones `pundit-backend`, installs it and runs it as a service, on a fixed elastic
IP, connected to PostgreSQL on RDS. GitHub Actions deploys on every push to `main`.

## How a deploy works

1. A push to `main` (or pressing Run workflow) starts `deploy.yml`.
2. Terraform replaces the EC2 server with a new Ubuntu 26.04 one.
3. On first boot, `user_data.tpl` clones the latest backend, installs it and starts it as a service.
4. The elastic IP `my_eip` is attached, so the URL never changes.
5. The RDS database `database-1` is opened to the new server on port 5432.
6. The updated `terraform.tfstate` is committed back to the repo.
7. A smoke test checks `/docs` and `/leaderboard`, retrying for up to about 10 minutes.

## Files

| File | Purpose |
|---|---|
| `main.tf` | Ubuntu AMI, security group, EC2 `server`, elastic IP and RDS lookups, `public_url` output |
| `variables.tf` | Region, instance type, port, backend repo URL; `db_pwd` and `admin_key` default to `""` |
| `user_data.tpl` | First-boot script: clone, install, write `/etc/pundit.env`, start the `pundit` systemd service |
| `.github/workflows/deploy.yml` | Deploy on push or button; replace the server; commit state; smoke test |
| `.github/workflows/destroy.yml` | Tear the server down (button only) |

## One-time setup

1. In `variables.tf`, set `backend_repo_url` to your public backend repo.
2. Start the AWS Academy lab (wait for the green dot), open the AWS console, then:
   - create an **RDS PostgreSQL** database with identifier **database-1** (note the master password);
   - allocate an **elastic IP** and add the tag **name = my_eip** (key `name` in lowercase: tag keys
     are case-sensitive, and Terraform looks for exactly this one).
3. In this repo on GitHub: **Settings → Secrets and variables → Actions**, add:
   - `DB_PWD`: the RDS master password;
   - `ADMIN_KEY`: a long random string of letters and numbers.
4. **Settings → Actions → General → Workflow permissions → Read and write permissions.**

## Every lab session

1. Start the lab, open **AWS Details → AWS CLI: Show**.
2. Update the secrets `AWS_ACCESS_KEY_ID`, `AWS_SECRET_ACCESS_KEY`, `AWS_SESSION_TOKEN`.
3. Push a commit, or **Actions → Deploy → Run workflow**.
4. Open the URL printed at the end of the run, plus `docs`: `http://<elastic-ip>:8000/docs`.

The API runs as a systemd service, so it starts again by itself if the lab stops and restarts the
server. Run a deploy to pick up new backend code.

## When finished

**Actions → Destroy → Run workflow**, then **End Lab**. Destroy before deleting the RDS database or
the elastic IP: Terraform looks both up.

## Debugging

Open a terminal on the server: 
**EC2 → Instances → pundit → Connect → EC2 Instance Connect → Connect**
Then run:

```bash
sudo cat /var/log/pundit-setup.log  # install output
sudo systemctl status pundit  # is the API running?
cat ~/pundit-backend/server.log  # the API's own log
```

If a deploy fails on leftovers from an earlier session, 
delete old `pundit` instances and the `pundit-sg` security group in the console and run the deploy again.