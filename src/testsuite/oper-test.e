# ngIRCd test suite
# IRC Operator privileges test

spawn telnet 127.0.0.1 6789
set op $spawn_id
expect {
	timeout { exit 1 }
	"Connected"
}
send "nick nick\r"
send "user user . . :User\r"
expect {
	timeout { exit 1 }
	"376"
}

# Limited IRC Operator: KLINE only
send "oper LimitedOp 456\r"
expect {
	timeout { exit 1 }
	"381 nick :You are now an IRC Operator"
}
send "stats L\r"
expect {
	timeout { exit 1 }
	"211 nick " { exit 1 }
	"481 nick :Permission denied"
}
send "gline *!*@gline.example 60 :Test\r"
expect {
	timeout { exit 1 }
	"481 nick :Permission denied"
}
send "kline bad!*@kline.example 60 :Test\r"
send "stats k\r"
expect {
	timeout { exit 1 }
	"216 nick k bad!*@kline.example "
}
expect {
	timeout { exit 1 }
	"219 nick k :End of STATS report"
}
send "kline bad!*@kline.example\r"
send "stats k\r"
expect {
	timeout { exit 1 }
	"216 nick k bad!*@kline.example " { exit 1 }
	"219 nick k :End of STATS report"
}
send "privmsg \$ngircd.test.server :Mass message\r"
expect {
	timeout { exit 1 }
	"PRIVMSG nick :Mass message" { exit 1 }
	"481 nick :Permission denied"
}

# Without mode "+o", there are no privileges
send "mode nick -o\r"
expect {
	timeout { exit 1 }
	"MODE nick :-o"
}
send "kline bad!*@kline.example 60 :Test\r"
expect {
	timeout { exit 1 }
	"481 nick :Permission denied"
}

# IRC Operator with all privileges
send "oper TestOp 123\r"
expect {
	timeout { exit 1 }
	"381 nick :You are now an IRC Operator"
}
send "stats L\r"
expect {
	timeout { exit 1 }
	"481 nick" { exit 1 }
	"211 nick "
}
expect {
	timeout { exit 1 }
	"219 nick L :End of STATS report"
}
send "privmsg \$ngircd.test.server :Mass message\r"
expect {
	timeout { exit 1 }
	"481 nick" { exit 1 }
	"PRIVMSG nick :Mass message"
}

# Clients that get mode "+o" from a server
spawn telnet 127.0.0.1 6789
set other $spawn_id
expect {
	timeout { exit 1 }
	"Connected"
}
send "nick other\r"
send "user user . . :User\r"
expect {
	timeout { exit 1 }
	"376"
}

spawn telnet 127.0.0.1 6789
set server $spawn_id
expect {
	timeout { exit 1 }
	"Connected"
}
send "PASS pwd1 0210-IRC+ ngIRCd|testsuite0:CHLMSX P\r"
send "SERVER ngircd.test.server3 :Testsuite Server Emulation\r"
expect {
	timeout { exit 1 }
	":ngircd.test.server 376 "
}
send ":ngircd.test.server3 376 ngircd.test.server :End of MOTD command\r"
expect {
	timeout { exit 1 }
	":ngircd.test.server PING :ngircd.test.server"
}
send ":ngircd.test.server3 PONG :ngircd.test.server\r"

# Without OPER, there are all privileges
send ":ngircd.test.server3 MODE other +o\r"
expect {
	-i $other
	timeout { exit 1 }
	":ngircd.test.server3 MODE other :+o"
}
send -i $other "stats L\r"
expect {
	-i $other
	timeout { exit 1 }
	"481 other" { exit 1 }
	"211 other "
}
expect {
	-i $other
	timeout { exit 1 }
	"219 other L :End of STATS report"
}

# The link to ngircd.test.server3 has "AcceptGLines" set: accept the
# G-Lines of its IRC Operators, but not their K-Lines. Check the lists
# using the server link, as it doesn't race with others.
send -i $server ":ngircd.test.server3 NICK hopm 1 ~hopm hopm.example 1 +o :HOPM\r"
send -i $server ":hopm GLINE *!*@remote.example 60 :Test\r"
send -i $server ":hopm STATS g\r"
expect {
	-i $server
	timeout { exit 1 }
	":ngircd.test.server 481 hopm" { exit 1 }
	"216 hopm g *!*@remote.example "
}
expect {
	-i $server
	timeout { exit 1 }
	"219 hopm g :End of STATS report"
}
send -i $server ":hopm GLINE *!*@remote.example\r"
send -i $server ":hopm STATS g\r"
expect {
	-i $server
	timeout { exit 1 }
	"216 hopm g *!*@remote.example " { exit 1 }
	"219 hopm g :End of STATS report"
}
send -i $server ":hopm KLINE bad!*@remote.example 60 :Test\r"
expect {
	-i $server
	timeout { exit 1 }
	":ngircd.test.server 481 hopm :Permission denied"
}

# ... and the G-Lines that the server sends on its own, too
send -i $server ":ngircd.test.server3 GLINE *!*@burst.example 60 :Burst\r"
send -i $server ":hopm STATS g\r"
expect {
	-i $server
	timeout { exit 1 }
	":ngircd.test.server 481 ngircd.test.server3" { exit 1 }
	"216 hopm g *!*@burst.example "
}
expect {
	-i $server
	timeout { exit 1 }
	"219 hopm g :End of STATS report"
}
send -i $server ":ngircd.test.server3 GLINE *!*@burst.example\r"
send -i $server ":hopm STATS g\r"
expect {
	-i $server
	timeout { exit 1 }
	"216 hopm g *!*@burst.example " { exit 1 }
	"219 hopm g :End of STATS report"
}

send -i $server ":ngircd.test.server3 QUIT\r"
expect {
	-i $server
	timeout { exit 1 }
	"ERROR :Closing connection"
}

foreach id [list $op $other] {
	send -i $id "quit\r"
	expect {
		-i $id
		timeout { exit 1 }
		"ERROR"
	}
}

# -eof-
