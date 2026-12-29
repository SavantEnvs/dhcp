// Package ztpv6 fuzzes the DHCPv6 ZTP vendor-options and remote-ID parsers.
package ztpv6

import (
	"github.com/insomniacslk/dhcp/dhcpv6"
	"github.com/insomniacslk/dhcp/dhcpv6/ztpv6"
)

func Fuzz(data []byte) int {
	pkt, err := dhcpv6.FromBytes(data)
	if err != nil {
		return -1
	}
	if vd, err := ztpv6.ParseVendorData(pkt); err == nil && vd != nil {
		_ = *vd
	}
	if c, err := ztpv6.ParseRemoteID(pkt); err == nil && c != nil {
		c.FormatCircuitID()
	}
	return 0
}
