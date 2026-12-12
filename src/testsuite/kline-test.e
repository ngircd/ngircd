# ngIRCd test suite
# K-Line test: masks are matched against IP addresses, too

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

send "mode nick +s\r"
expect {
	timeout { exit 1 }
	"MODE nick :+s"
}

# Enable DNS lookups, so that new clients get the hostname "localhost"
# instead of their IP address
set f [open "T-ngircd1.conf" r]
set conf [read $f]
close $f
set f [open "T-ngircd1.conf" a]
puts $f "\[Options\]\n\tDNS = yes"
close $f

send "rehash\r"
expect {
	timeout { exit 1 }
	"Re-reading of configuration done"
}

set main $spawn_id
spawn telnet 127.0.0.1 6789
expect {
	timeout { exit 1 }
	"Connected"
}
send "nick klnick\r"
send "user user . . :User\r"
expect {
	timeout { exit 1 }
	-re "001 klnick :\[^\r\]*!\[^\r\]*@(\[^\r\]+)\r"
}
if {$expect_out(1,string) == "127.0.0.1"} {
	# Can't test without a hostname: restore the configuration and skip
	set f [open "T-ngircd1.conf" w]
	puts -nonewline $f $conf
	close $f
	set spawn_id $main
	send "rehash\r"
	expect {
		timeout { exit 1 }
		"Re-reading of configuration done"
	}
	puts "Hostname of 127.0.0.1 not resolved, skipping test."
	exit 77
}
expect {
	timeout { exit 1 }
	"376"
}
set client $spawn_id

# A new K-Line for the IP address disconnects the client ...
set spawn_id $main
send "kline klnick!*@127.0.0.1 60 :IP test\r"
expect {
	timeout { exit 1 }
	"added \"klnick!*@127.0.0.1\" to K-Line list"
}
set spawn_id $client
expect {
	timeout { exit 1 }
	"ERROR :Closing connection"
}

# ... and rejects new connections of the client
spawn telnet 127.0.0.1 6789
expect {
	timeout { exit 1 }
	"Connected"
}
send "nick klnick\r"
send "user user . . :User\r"
expect {
	timeout { exit 1 }
	"001 klnick" { exit 1 }
	"ERROR :Closing connection"
}

# Clean up: remove the K-Line and restore the configuration
set spawn_id $main
send "kline klnick!*@127.0.0.1\r"
expect {
	timeout { exit 1 }
	"deleted \"klnick!*@127.0.0.1\" from K-Line list"
}

set f [open "T-ngircd1.conf" w]
puts -nonewline $f $conf
close $f

send "rehash\r"
expect {
	timeout { exit 1 }
	"Re-reading of configuration done"
}

send "quit\r"
expect {
	timeout { exit 1 }
	"ERROR"
}

# -eof-
