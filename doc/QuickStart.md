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
settings into one or more files in this directory (create it, if it doesn't
exist): this way you don't get any clashes when updating ngIRCd.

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

To run ngIRCd as a service on Linux systems using systemd, install the unit
file `contrib/ngircd.service` as described in `INSTALL.md`, and start it:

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

## Predefined Channels

Usually a channel is created when the first user joins it, who becomes its
channel operator, and it vanishes when the last user leaves it. Channels
configured in `[Channel]` sections are created on startup instead, get the
"persistent" mode `P`, and stay even without any members:

``` ini
[Channel]
Name = #support
Topic = Ask your questions here
Modes = +tnk secret
```

`Modes` sets the initial channel modes like a `MODE` command, so this channel
requires the key "secret" to join it. Set `Autojoin = yes` to join all users
to a channel automatically when they connect.

*Please Note*: As the channel already exists, nobody becomes channel operator
by joining it. Only IRC Operators get channel operator status when they join
a persistent channel (option `OperChanPAutoOp` in the `[Options]` section).

## Private Server

To restrict access to your server, configure a password in the `[Global]`
section, which all users must send with the `PASS` command to connect; most
IRC clients call this "server password":

``` ini
[Global]
Password = secret
Listen = 127.0.0.1,192.168.1.10
```

`Listen` limits the IP addresses ngIRCd listens on, in this example to the
local host and an internal network address, so that the server isn't reachable
from the Internet at all.

By default, ngIRCd accepts 5 connections from a single IP address: raise
`MaxConnectionsIP` in the `[Limits]` section when many users connect from the
same address, for example from behind a NAT router.

When ngIRCd has been compiled with PAM support (see `ngircd --version`), it
ignores `Password` and authenticates users with PAM instead, unless `PAM = no`
is set in the `[Options]` section. See [`PAM.txt`](PAM.txt) for how to
configure individual passwords for all users with PAM.

## Linking Two Servers

To build an IRC network, link two (or more) servers: each server needs a
`[Server]` section for the other one. Its `Name` must match the `Name` in the
`[Global]` section of the other server, and the passwords must match
crosswise: `MyPassword` is sent to the other server, which must have it
configured as `PeerPassword`, and vice versa.

At least one server must establish the connection: configure the `Host` and
`Port` of the other server there, which is required for linking the servers
manually with the `CONNECT` command, too. Both servers can be configured this
way: they try to connect every `ConnectRetry` seconds (60 by default) as long
as they aren't linked, and if both connect at the same time, the duplicate
connection is dropped.

In this example, `irc1.example.net` establishes the connection:

``` ini
[Server]
Name = irc2.example.net
Host = irc2.example.net
Port = 6667
MyPassword = secret1
PeerPassword = secret2
```

The other server only waits for the incoming connection on one of its regular
`Ports`. So on `irc2.example.net` (with `Name = irc2.example.net` in its
`[Global]` section), configure:

``` ini
[Server]
Name = irc1.example.net
MyPassword = secret2
PeerPassword = secret1
```

When the link is up, both servers log a line like
`Server "irc2.example.net" registered (connection 8, 1 hop - direct link).`,
and the IRC command `LINKS` lists both servers. When the connection breaks,
the first server reconnects automatically. IRC Operators can link and unlink
servers manually with the `CONNECT` and `SQUIT` commands; set `Passive = yes`
to only link on `CONNECT` and not automatically.

The server-server link isn't encrypted by default: to encrypt it, set
`SSLConnect = yes` on both sides and `Port` to an SSL port of the other server,
see [`SSL.md`](SSL.md). Please see the `[Server]` section in the
`ngircd.conf`(5) manual page for all options, like `Group` for alternative
servers to connect to.

## Configuring SSL/TLS Encryption

Please see the file [`SSL.md`](SSL.md) in the `doc/` directory for details.

## IRC Services

ngIRCd itself doesn't support registering nicknames or channels, or giving
users channel operator status automatically ("auto-op"). Use *IRC Services*
like [Atheme](https://atheme.org/) or [Anope](https://www.anope.org/) for this,
which link to ngIRCd like a regular server: see the file
[`Services.txt`](Services.txt) in the `doc/` directory for setup instructions.
