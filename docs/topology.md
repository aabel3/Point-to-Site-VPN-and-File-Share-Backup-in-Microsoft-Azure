# Topology and Resources

![Architecture](images/topology.svg)

Use your own assigned address space wherever the examples show `10.20.0.0/16`.

## Naming

Every resource name starts with your prefix (your name). Replace `<prefix>` below.

| Resource | Name |
|---|---|
| Resource group, region 1 | `<prefix>-R1` |
| Resource group, region 2 | `<prefix>-R2` |
| VNet, region 1 / region 2 | `<prefix>-vnet1` / `<prefix>-vnet2` |
| VPN gateway | `<prefix>-vpngw` (public IP `<prefix>-vpngw-ip`) |
| Storage account | `<prefix>store` (lowercase letters and digits, 3 to 24 characters, globally unique) |
| File share | `<prefix>share` |
| Private endpoint | `<prefix>-pe-files` |
| VM | `<prefix>-vm` |
| Recovery Services vault | `<prefix>-rsv` |
| Backup policy | `<prefix>-files-policy` |

## Addressing (example)

| Network | Range | Used for |
|---|---|---|
| `<prefix>-vnet1` | `10.20.1.0/24` | Region 1 |
| `files` subnet | `10.20.1.0/26` | Private endpoint of the storage account |
| `GatewaySubnet` | `10.20.1.64/27` | VPN gateway (name must be exactly `GatewaySubnet`) |
| `<prefix>-vnet2` | `10.20.2.0/24` | Region 2 |
| `vm` subnet | `10.20.2.0/26` | The Windows VM |
| P2S address pool | `172.16.201.0/24` | Addresses given to VPN clients. Must not overlap any VNet |

The two VNets do not need to be peered. The VM reaches VNet1 through the P2S tunnel.

## SKUs and licensing

| Item | Choice | Notes |
|---|---|---|
| VPN gateway | `VpnGw1`, route-based | Needed for certificate-based P2S with IKEv2 or SSTP. The Basic SKU does not offer the same options |
| Gateway public IP | Standard, static | |
| VM image | Windows Server 2022 Datacenter | The Windows licence is included in the VM price |
| Storage | Standard, LRS | Azure Files, SMB |
| Backup | Recovery Services vault, snapshot tier | Billed per protected instance plus snapshot storage |
| Certificates | Self-signed root and client | No licence needed. Created with [create-p2s-certificates.ps1](../scripts/create-p2s-certificates.ps1) |

There are no separate licence keys in this project. Say which SKUs you used and how the certificates were created when you present it.
