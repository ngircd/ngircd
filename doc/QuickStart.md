# [ngIRCd](https://ngircd.barton.de) - Quick Start

This *Quick Start* document explains how to install, configure, and run ngIRCd,
the lightweight Internet Relay Chat (IRC) server, from a first single server to
a setup ready for use.

## Installation

You can install ngIRCd in one of these ways:

- Build and install it from source as described in `INSTALL.md`: in short, run
  `./configure`, `make`, and `make install`, which installs ngIRCd in
  `/usr/local/` by default. This document assumes this kind of installation.
- Use the package of your operating system, if available. Packages may lag
  behind the latest release and use different paths, like `/etc/ngircd/`.
- Run the prebuilt container image, see [`Container.md`](Container.md).

`ngircd --version` lists the features ngIRCd has been compiled with, like
"+SSL" for SSL/TLS support.

## Configuration File and Drop-in Directory

The ngIRCd daemon can be run without any configuration file using built-in
defaults, but you want to set at least a few options.

The configuration file is `/usr/local/etc/ngircd.conf` by default. In addition,
ngIRCd reads all files matching `*.conf` in the "drop-in" directory
`/usr/local/etc/ngircd.conf.d/` (option `IncludeDir` in the `[Options]`
section). It is a good idea to not edit `ngircd.conf` itself but to put your
settings into one or more files in this directory: this way you don't get any
clashes when updating ngIRCd.

Run `ngircd --configtest` to see which configuration file and drop-in directory
ngIRCd uses, and how it interprets all the settings: it shows errors, warnings,
and hints, too. Make it a habit to run it after *each* change of the
configuration!

### Configuration File Syntax

The configuration consists of sections, which begin with the name of the
section in square brackets (like `[Global]`), and parameters of the form
`name = value`. Section and parameter names are not case sensitive. Comments
start with `#` or `;`.

The sample configuration file `sample-ngircd.conf` lists all available options,
see the `doc/` directory or the
[homepage](https://ngircd.barton.de/doc/sample-ngircd.conf). Its lines commented
out with `;` show example or default settings, the lines using `#` describe the
options. The `ngircd.conf`(5) manual page describes all options in depth.

## Simple Single-Instance Server

A good starting point is to configure the name of the server and some
administrative information, which the IRC standards require (otherwise ngIRCd
logs a warning on startup), for example in `ngircd.conf.d/local.conf`:

``` ini
[Global]
Name = irc.example.net
AdminInfo1 = Example IRC Server
AdminInfo2 = Anywhere On Earth
AdminEMail = admin@irc.example.net
```

*Please Note*: The server `Name` looks like a DNS hostname, but it is not: it
is the unique ID of the server in the IRC network and not related to your
server's fully qualified domain name (FQDN) in any way. It can be an arbitrary
string, but it *must* contain at least one dot (".") character!

By default, ngIRCd listens on port 6667 on all IP addresses of the system: use
the `Ports` and `Listen` options in the `[Global]` section to change this.

## Starting ngIRCd

To try out your configuration, you can run ngIRCd in the foreground: it then
logs all messages to the console, and you can stop it with CTRL-C.

``` shell
sudo ngircd --nodaemon
```

When started with root privileges, ngIRCd switches to the user and group set
with `ServerUID` and `ServerGID` in the `[Global]` section, or to "nobody" when
they aren't set.

To run ngIRCd as a service on Linux systems using systemd, adjust the path to
the `ngircd` executable (`/usr/local/sbin/ngircd`) and the user name in the unit
file `contrib/ngircd.service`, install it in `/etc/systemd/system/`, and start
it:

``` shell
sudo systemctl enable --now ngircd
```

To reload the configuration while ngIRCd is running, use
`systemctl reload ngircd`, send it the `HUP` signal, or use the `REHASH`
command as IRC Operator (see below).

## Checking Your Setup

ngIRCd logs to syslog when running as a daemon, which ends up in files in
`/var/log/` or in the systemd journal (`journalctl -u ngircd`), depending on
your system. On startup it logs a line like
"Now listening on [0.0.0.0]:6667 (socket 7)" for each address and port it
listens on.

To test the server, connect to it with an IRC client, or with
`nc localhost 6667` and send `NICK test` and `USER test 0 * :Test`.

## Add a Local IRC Operator

Some IRC commands, like `REHASH`, require the user to authenticate to the
daemon to become an *IRC Operator* first. So let's configure an *Operator*
account:

``` ini
[Operator]
# ID of the operator (not related to the nickname)
Name = BigOp
# Password of the IRC operator
Password = secret
# Optional mask from which OPER will be accepted
;Mask = *!ident@somewhere.example.com
```

Now you can use the IRC command `OPER BigOp secret` to get *IRC Operator*
status on that server. Please choose a sensible password, and enable the `Mask`
setting whenever possible! ngIRCd logs why `OPER` commands fail (bad password,
unauthorized host mask, ...).

You can have as many `[Operator]` sections as you like, configuring multiple
different IRC Operators.

By default, IRC Operators can't change modes of channels they haven't joined.
To allow them to use the `MODE` command on all channels, set
`OperCanUseMode = yes` in the `[Options]` section.

## Configuring SSL/TLS Encryption

Please see the file [`SSL.md`](SSL.md) in the `doc/` directory for details.

## IRC Services

ngIRCd itself doesn't support registering nicknames or channels, or giving
users channel operator status automatically ("auto-op"). Use *IRC Services*
like [Atheme](https://atheme.org/) or [Anope](https://www.anope.org/) for this,
which link to ngIRCd like a regular server: see the file
[`Services.txt`](Services.txt) in the `doc/` directory for setup instructions.
