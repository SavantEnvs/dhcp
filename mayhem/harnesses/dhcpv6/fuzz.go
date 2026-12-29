// Package dhcpv6 fuzzes dhcpv6.FromBytes (messages and relay messages, all options).
package dhcpv6

import "github.com/insomniacslk/dhcp/dhcpv6"

func Fuzz(data []byte) int {
	msg, err := dhcpv6.FromBytes(data)
	if err != nil {
		return -1
	}
	msg.ToBytes()
	msg.String()
	msg.Summary()
	return 0
}
