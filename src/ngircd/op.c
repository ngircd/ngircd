/*
 * ngIRCd -- The Next Generation IRC Daemon
 * Copyright (c)2001-2018 Alexander Barton (alex@barton.de) and Contributors.
 *
 * This program is free software; you can redistribute it and/or modify
 * it under the terms of the GNU General Public License as published by
 * the Free Software Foundation; either version 2 of the License, or
 * (at your option) any later version.
 * Please read the file COPYING, README and AUTHORS for more information.
 */

#include "portab.h"

/**
 * @file
 * IRC operator functions
 */

#include <assert.h>

#include "conn-func.h"
#include "channel.h"
#include "conf.h"
#include "log.h"
#include "parse.h"
#include "messages.h"
#include "irc-write.h"

#include "op.h"

/**
 * Return and log a "no privileges" message.
 */
GLOBAL bool
Op_NoPrivileges(CLIENT * Client, REQUEST * Req)
{
	CLIENT *from = NULL;

	if (Req->prefix)
		from = Client_Search(Req->prefix);

	if (from) {
		Log(LOG_NOTICE|LOG_snotice,
		    "No privileges: client \"%s\" (%s), command \"%s\"!",
		    Req->prefix, Client_Mask(Client), Req->command);
		return IRC_WriteErrClient(from, ERR_NOPRIVILEGES_MSG,
					  Client_ID(from));
	} else {
		Log(LOG_NOTICE|LOG_snotice,
		    "No privileges: client \"%s\", command \"%s\"!",
		    Client_Mask(Client), Req->command);
		return IRC_WriteErrClient(Client, ERR_NOPRIVILEGES_MSG,
					  Client_ID(Client));
	}
} /* Op_NoPrivileges */

/**
 * Check that the originator of a request is an IRC operator and allowed
 * to administer this server.
 *
 * Local IRC Operators have the privileges of the [Operator] block they
 * used in the OPER command, and all if a server set mode "+o" instead.
 *
 * @param Client Client from which the command has been received.
 * @param Req Request structure.
 * @param Privileges Required privileges (PRIV_xxx).
 * @return CLIENT structure of the client that initiated the command or
 *	   NULL if client is not allowed to execute operator commands.
 */
GLOBAL CLIENT *
Op_Check(CLIENT *Client, REQUEST *Req, int Privileges)
{
	CLIENT *c;
	int has_privileges;

	assert(Client != NULL);
	assert(Req != NULL);
	assert(Privileges > 0 && (Privileges & ~PRIV_ALL) == 0);

	if (Client_Type(Client) == CLIENT_SERVER && Req->prefix)
		c = Client_Search(Req->prefix);
	else
		c = Client;

	if (!c)
		return NULL;
	if (Client_Type(Client) == CLIENT_SERVER
	    && Client_Type(c) == CLIENT_SERVER)
		return c;
	if (!Client_HasMode(c, 'o'))
		return NULL;

	if (Client_Conn(c) > NONE)
		has_privileges = Conn_Privileges(Client_Conn(c));
	else if (Conf_AllowRemoteOper)
		has_privileges = PRIV_ALL;
	else
		return NULL;

	if ((has_privileges & Privileges) != Privileges)
		return NULL;

	/* The client is a local IRC operator, or this server is configured
	 * to trust remote operators, and it has the required privileges. */
	return c;
} /* Op_Check */

/* -eof- */
