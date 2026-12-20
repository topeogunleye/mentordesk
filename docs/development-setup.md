# MentorDesk development environment

The development stack targets Ubuntu 24.04 under WSL 2, Ruby 3.4.13, Node.js 24.24.0, Rails 8.1 and PostgreSQL. The repository is currently at the project planning stage. Application startup instructions will be added when the API and frontend are scaffolded.

## 1. Ubuntu prerequisites

Open Ubuntu 24.04 on Windows. Install the operating system packages using your own Ubuntu password when `sudo` asks for it.

```bash
sudo apt update
sudo apt install -y build-essential rustc libssl-dev libyaml-dev zlib1g-dev libgmp-dev libpq-dev libreadline-dev libffi-dev pkg-config git curl ca-certificates unzip postgresql
```

These packages provide the native Ruby gem compilation tools and PostgreSQL libraries needed by Rails.

## 2. Runtime manager and versions

Install [Mise](https://mise.jdx.dev/getting-started.html) in your Ubuntu user account if it is missing.

```bash
curl -fsSL https://mise.run | sh
```

Open the project directory and install the versions pinned in `mise.toml`.

```bash
~/.local/bin/mise trust
~/.local/bin/mise install
~/.local/bin/mise exec -- ruby -v
~/.local/bin/mise exec -- node -v
~/.local/bin/mise exec -- bundle -v
```

The expected runtime versions are Ruby 3.4.13 and Node.js 24.24.0. Using `mise exec` makes the pinned tools available for each command without depending on shell startup configuration.

## 3. Rails

Install the Rails generator once the build dependencies are present.

```bash
~/.local/bin/mise exec -- gem install rails --version 8.1.4.1 --no-document
~/.local/bin/mise exec -- rails --version
```

The application will declare its Rails dependency when the API is created.

## 4. Local PostgreSQL

Start the database and create a development database role matching your Ubuntu username if it does not already exist. This permits local peer authentication and database creation for Rails.

```bash
sudo service postgresql start
sudo -u postgres createuser --createdb "$(whoami)"
psql -d postgres -c 'SELECT version();'
```

If PostgreSQL reports that the role already exists, verify the connection using the final command.

## 5. Verify readiness

- Ruby, Node.js, npm and Bundler report the expected versions.
- Rails reports its version.
- PostgreSQL is running and accepts a local connection as your development user.
- VS Code can open the project through its WSL extension.

References: [Rails installation guide](https://guides.rubyonrails.org/install_ruby_on_rails.html), [PostgreSQL on Ubuntu](https://www.postgresql.org/download/linux/ubuntu/), [WSL file-system guidance](https://learn.microsoft.com/windows/wsl/interop).
