# Topology and Resources

![Architecture](images/topology.svg)

Use your own assigned address space wherever the examples show `10.20.1.0/26`, `10.20.2.0/24` and `172.16.201.0/28`.

## Naming

Every resource name starts with your prefix (your name). Replace `<prefix>` below.

| Resource | Name |
|---|---|
| Resource group, region 1 | `<prefix>-R1` |
| Resource group, region 2 | `<prefix>-R2` |
| VNet, region 1 / region 2 | `<prefix>-VNet-R1` / `<prefix>-VNet-R2` |
| VPN gateway | `<prefix>-vpn-gateway-R1` (public IP `<prefix>-Public-IP-Address-R1`) |
| Storage account | `<prefix>storageaccount` (lowercase letters and digits, 3 to 24 characters, globally unique) |
| File share | `<prefix>-files` |
| Private endpoint | `<prefix>-pe-files` |
| VM | `<prefix>-West-US-VM` |
| Recovery Services vault | `<prefix>-rsv-region1` |
| Backup policy | `<prefix>-backup-policy` |

## Addressing (example)

| Network | Range | Used for |
|---|---|---|
| `<prefix>-VNet-R1` | `10.20.1.0/26` | Region 1 (East US) |
| `GatewaySubnet` | `10.20.1.0/27` | VPN gateway (name must be exactly `GatewaySubnet`) |
| `files` subnet | `10.20.1.32/27` | Private endpoint of the storage account |
| `<prefix>-VNet-R2` | `10.20.2.0/24` | Region 2 (West US) |
| `vnet2-subnet` | `10.20.2.0/24` | The Windows VM |
| P2S address pool | `172.16.201.0/28` | Addresses given to VPN clients. Must not overlap any VNet |

The two VNets do not need to be peered. The VM reaches VNet1 through the P2S tunnel.

## SKUs and licensing

| Item | Choice | Notes |
|---|---|---|
| VPN gateway | `VpnGw1AZ`, Generation1, route-based | Zone-redundant, active-active disabled. Needed for certificate-based P2S with IKEv2 or SSTP |
| Gateway public IP | Standard, zone-redundant | |
| VM | Windows 10, `Standard_D2s_v3`, Standard SSD | The Windows licence is included in the VM price |
| Storage | Standard, LRS | Azure Files, SMB |
| Backup | Recovery Services vault, snapshot tier | Billed per protected instance plus snapshot storage |
| Certificates | Self-signed root and client | No licence needed. Created with [create-p2s-certificates.ps1](../scripts/create-p2s-certificates.ps1) |

There are no separate licence keys in this project. Say which SKUs you used and how the certificates were created when you present it.
