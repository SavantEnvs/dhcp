// Package dhcpv4 fuzzes dhcpv4.FromBytes and the lazy option getters.
package dhcpv4

import "github.com/insomniacslk/dhcp/dhcpv4"

func Fuzz(data []byte) int {
	d, err := dhcpv4.FromBytes(data)
	if err != nil {
		return -1
	}
	d.ToBytes()
	d.String()
	d.Summary()
	d.FlagsToString()
	d.MessageType()
	d.ServerIdentifier()
	d.RequestedIPAddress()
	d.BroadcastAddress()
	d.Router()
	d.ClasslessStaticRoute()
	d.NTPServers()
	d.NetBIOSNameServers()
	d.DNS()
	d.DomainName()
	d.HostName()
	d.RootPath()
	d.BootFileNameOption()
	d.TFTPServerName()
	d.ClassIdentifier()
	d.ClientArch()
	d.DomainSearch()
	d.TimeOffset(0)
	d.IPAddressLeaseTime(0)
	d.IPAddressRenewalTime(0)
	d.IPAddressRebindingTime(0)
	d.IPv6OnlyPreferred()
	d.MaxMessageSize()
	d.AutoConfigure()
	d.Message()
	d.ParameterRequestList()
	d.RelayAgentInfo()
	d.SubnetMask()
	d.UserClass()
	d.VIVC()
	return 0
}
