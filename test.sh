set -eu
swiftc Restore.swift Tests.swift -o /tmp/hswr-tests
p="$HOME/Documents/Resolume Wire/Patches"
/tmp/hswr-tests "$p/Hs saber 1.cwired" "$p/HS Saber AB.cwired" /tmp/hswr-test.wired "$p/JuiceBar Wire/Physarum.wired" "$p/JuiceBar Wire/Half Toned Motion.wired"
