// Package ztpv4 fuzzes the ZTP vendor-class / circuit-ID parsers on a parsed DHCPv4 packet.
package ztpv4

import (
	"github.com/insomniacslk/dhcp/dhcpv4"
	"github.com/insomniacslk/dhcp/dhcpv4/ztpv4"
)

func Fuzz(data []byte) int {
	pkt, err := dhcpv4.FromBytes(data)
	if err != nil {
		return -1
	}
	if vd, err := ztpv4.ParseVendorData(pkt); err == nil && vd != nil {
		_ = *vd
	}
	if c, err := ztpv4.ParseCircuitID(pkt); err == nil && c != nil {
		c.FormatCircuitID()
	}
	return 0
}
