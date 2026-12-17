# ngIRCd test suite
# WEBIRC test

spawn telnet 127.0.0.1 6789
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

send "oper TestOp 123\r"
expect {
	timeout { exit 1 }
	"381 nick"
}

send "mode nick +c\r"
expect {
	timeout { exit 1 }
	"MODE nick :+c"
}

set main $spawn_id
spawn telnet 127.0.0.1 6789
expect {
	timeout { exit 1 }
	"Connected"
}

# A wrong password is rejected
send "webirc wrong user gateway.example.com 192.0.2.1\r"
expect {
	timeout { exit 1 }
	"464"
}

send "webirc webircpwd user gateway.example.com 192.0.2.1\r"
send "nick wnick\r"
send "user user . . :User\r"
expect {
	timeout { exit 1 }
	"376"
}
set client $spawn_id

# The connect notice contains the IP address given by WEBIRC. The user
# name has no "~" when ngIRCd is built with IDENT support, as WEBIRC set it.
set spawn_id $main
expect {
	timeout { exit 1 }
	-re {Client connecting: wnick \(~?user@192\.0\.2\.1\) \[127\.0\.0\.1\]} { exit 1 }
	-re {Client connecting: wnick \(~?user@192\.0\.2\.1\) \[192\.0\.2\.1\]}
}

set spawn_id $client
send "quit\r"
expect {
	timeout { exit 1 }
	"ERROR"
}

set spawn_id $main
send "quit\r"
expect {
	timeout { exit 1 }
	"ERROR"
}

# -eof-
