# [ngIRCd](https://ngircd.barton.de) - IRC Services

ngIRCd doesn't implement a "special IRC services interface", but services
acting as a "regular servers" ("pseudo servers") are supported, either
using the IRC protocol as defined in RFC 1459 or RFC 2812.

These IRC services packages support ngIRCd:

- [Anope](https://www.anope.org/) 2.0 or later, using its "ngircd" protocol
  module.
- [Atheme](https://atheme.github.io/) 7.2 or later, using its "ngircd"
  protocol module (marked as "experimental").

This document describes setting up ngIRCd and these services. The examples
assume that the services run on the same host as ngIRCd and connect to it on
port 6667.

Please let us know if you are successfully using other IRC service packages or
which problems you encounter -- thanks!

## Setting up ngIRCd

The "pseudo server" handling the IRC services is configured as a regular
remote server in a `[Server]` section of `ngircd.conf`(5), which waits for the
services to connect (no `Host` and `Port`). In addition the variable
`ServiceMask` should be set, enabling this ngIRCd to recognize the "pseudo
users" as IRC services instead of regular IRC users:

``` ini
[Global]
Name = irc.example.net
Ports = 6667

[Server]
Name = services.example.net
MyPassword = secret
PeerPassword = secret
ServiceMask = *Serv
```

The examples use the same password in both directions, which works with all
the services packages described here.

## Setting up Anope

Anope 2.0 is the stable series; the configuration files described here are
named a little differently in the development series 2.1 (for example,
`anope.conf` instead of `services.conf`). At least the following settings have
to be adjusted, in addition to all the settings marked as required by Anope.

In `conf/services.conf`:

``` text
define
{
	name = "services.host"
	value = "services.example.net"
}

uplink
{
	host = "127.0.0.1"
	port = 6667
	password = "secret"
}

module
{
	name = "ngircd"
}

networkinfo
{
	# Must match the "MaxNickLength" setting of ngIRCd (default: 9)!
	nicklen = 9
}
```

Only one protocol module can be loaded: change the `name` in the existing
`module` block of the protocol module (like "inspircd3") to "ngircd" instead of
adding another one. If `nicklen` doesn't match the `MaxNickLength` setting of
ngIRCd, Anope logs a warning when it connects.

In `conf/nickserv.conf`:

``` text
module
{
	name = "nickserv"

	# Not required if you are running ngIRCd with a higher nickname limit
	# ("MaxNickLength") than 11 characters, but REQUIRED by default!
	guestnickprefix = "G-"
}
```

Anope appends up to 7 digits to the `guestnickprefix` (default: "Guest") when
it changes the nickname of a user, and the result must fit into the maximum
nickname length of ngIRCd.

## Setting up Atheme

Atheme (<https://atheme.github.io/>) uses the "ngircd" protocol module, which
it marks as "experimental", and is configured in `atheme.conf`:

``` text
loadmodule "protocol/ngircd";

serverinfo {
	name = "services.example.net";
	...
};

uplink "irc.example.net" {
	host = "127.0.0.1";
	port = 6667;
	password = "secret";
};
```

Atheme must load exactly one protocol module, and the name of the `uplink`
block must be the `Name` of ngIRCd. Atheme doesn't support encrypted (SSL/TLS)
server links.

The documentation of Atheme can be found in the `doc/` directory of the
Atheme source distribution.
