// Package label fuzzes rfc1035label.FromBytes (DNS labels with compression pointers).
package label

import "github.com/insomniacslk/dhcp/rfc1035label"

func Fuzz(data []byte) int {
	labels, err := rfc1035label.FromBytes(data)
	if err != nil {
		return -1
	}
	labels.ToBytes()
	labels.String()
	return 0
}
