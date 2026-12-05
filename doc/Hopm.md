# [ngIRCd](https://ngircd.barton.de) - Using HOPM

## Introduction

[HOPM](https://github.com/ircd-hybrid/hopm), the "Hybrid Open Proxy Monitor",
is a bot which scans the hosts of all clients connecting to an IRC server for
open proxies, and bans the hosts on which it finds one. It is the successor of
BOPM, which isn't maintained any more, and supports ngIRCd out of the box.

HOPM connects to the IRC server as an IRC Operator and learns about new clients
from the "Client connecting" notices that ngIRCd sends to IRC Operators with
user mode `c`. ngIRCd sends these notices only for its own clients, so you need
one HOPM instance for each server of your network you want to monitor.

## Configuring ngIRCd

Configure an `[Operator]` section for HOPM in `ngircd.conf`, and preferably
restrict it to the host HOPM is running on with `Mask`, which is matched
against the hostname of the client (like "localhost" when HOPM runs on the
same host):

``` ini
[Operator]
Name = hopm
Password = operpass
Mask = *!*@localhost
Privileges = kline
```

`Privileges` allows HOPM the `KLINE` command only, so that its password can't
be misused for other operator commands; use `gline, kline` when HOPM sets
G-Lines (see below). ngIRCd before release 30 doesn't support `Privileges`:
leave it out there.

## Configuring HOPM

Install HOPM as described in its documentation. Its sample configuration file
`reference.conf` already contains examples for ngIRCd. Adjust at least these
settings in the `irc` block of `hopm.conf`:

``` text
irc {
	server = "irc.example.net";
	port = 6667;
	oper = "hopm operpass";
	mode = "+c";
	connregex = "Client connecting: ([^ ]+) \\(([^@]+)@([^\\)]+)\\) \\[([0-9a-f\\.:]+)\\].*";
	kline = "KLINE *@%i 10800 :Open proxy found on your host.";
	...
};
```

The `oper` setting holds the name and password of the `[Operator]` section, and
`connregex` must be the only active one: comment out the examples for other
IRC daemons.

The `kline` command bans the host on the local server for three hours and
disconnects the client; use `GLINE` instead of `KLINE` to ban it on all servers
of the network. ngIRCd before release 30 matches K- and G-Lines against the
hostname of clients only: use `%h` (the hostname) instead of `%i` (the IP
address) like the example in `reference.conf` there, otherwise the ban doesn't
affect clients whose hostname could be resolved.

The other servers of the network accept the G-Lines of HOPM only if they enable
`AcceptGLines` in the `[Server]` section of the link towards the server HOPM is
connected to (ngIRCd 30 and later), or `AllowRemoteOper`, which trusts all
remote IRC Operators with all operator commands.

## Scan Target

HOPM tells each proxy to connect to `target_ip` and `target_port` (in the
`scanner` blocks), and considers the proxy open when it receives the
`target_string` through it. So the target must send a known line right after
a client connects. ngIRCd doesn't send anything before a client registers by
default: enable `NoticeBeforeRegistration` in the `[Options]` section to let
it send a line like `NOTICE * :*** Looking up your hostname`, and use your
ngIRCd as the target:

``` text
scanner {
	...
	target_ip = "192.0.2.1";
	target_port = 6667;
	target_string = "NOTICE * :*** Looking up your hostname";
};
```

`target_ip` must be a public IP address of your server, not "127.0.0.1". The
notice depends on the `DNS` and `Ident` settings: check which line your server
sends, for example with `nc irc.example.net 6667`. Alternatively, use another
service which sends a banner, like an SMTP or SSH server, as the target.
