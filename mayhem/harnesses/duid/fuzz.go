// Package duid fuzzes dhcpv6.DUIDFromBytes (LLT, EN, LL, UUID, opaque).
package duid

import "github.com/insomniacslk/dhcp/dhcpv6"

func Fuzz(data []byte) int {
	d, err := dhcpv6.DUIDFromBytes(data)
	if err != nil {
		return -1
	}
	d.ToBytes()
	d.String()
	d.DUIDType()
	return 0
}
