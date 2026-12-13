# Multi-Region Hub & Spoke — SSM Session Manager over Private Interface Endpoints

Private EC2 instances in **Singapore, Tokyo and Ireland** are managed with AWS Systems Manager Session Manager.
There is **no Internet Gateway, no NAT Gateway, and no VPC endpoint in any spoke VPC**.

- Each region has one **hub VPC** that holds the interface endpoints, plus **two spoke VPCs** that hold the instances.
- Spokes reach the hub's endpoints through **VPC peering**.
- **Route 53 private hosted zones (PHZs)** make AWS service names resolve to the endpoints' private IPs.
- The custom AMI (built with Packer) has the **SSM agent removed**, so every instance downloads it from S3 at first boot.
- There is **one S3 interface endpoint in Singapore only**. Tokyo and Ireland download the agent from it over **cross-region peering**.

---

## 1. Architecture

```text
 SINGAPORE (ap-southeast-1)
 ┌──────────────────────────────────────────────────────────────┐
 │  Hub 10.0.0.0/16   endpoints: ssm, ssmmessages, ec2messages, │
 │                               s3  <── only S3 endpoint       │
 │      ▲                    ▲                                  │
 │  Spoke1 10.10/16      Spoke2 10.20/16                        │
 └──────▲───────────────────────────────────────▲───────────────┘
        │ cross-region peering (S3 download)    │ cross-region peering (S3 download)
        │ Tokyo spoke1/spoke2 -> Singapore hub  │ Ireland spoke1/spoke2 -> Singapore hub
 TOKYO (ap-northeast-1)                   IRELAND (eu-west-1)
 ┌──────────────────────────────────┐     ┌──────────────────────────────────┐
 │  Spoke1 10.11/16  Spoke2 10.21/16│     │  Spoke1 10.12/16  Spoke2 10.22/16│
 │      ▼                ▼          │     │      ▼                ▼          │
 │  Hub 10.1.0.0/16                 │     │  Hub 10.2.0.0/16                 │
 │  endpoints: ssm, ssmmessages,    │     │  endpoints: ssm, ssmmessages,    │
 │             ec2messages          │     │             ec2messages          │
 └──────────────────────────────────┘     └──────────────────────────────────┘

 ▲ / ▼ = VPC peering.  SSM traffic -> own region's hub.  S3 download -> Singapore hub.
 No hub <-> hub peering: peering is not transitive, so each remote spoke peers
 directly with the Singapore hub.
```

### Traffic paths

| From | Traffic | Goes to | Path |
|---|---|---|---|
| Any spoke | SSM (`ssm`, `ssmmessages`, `ec2messages`) | **Own region's hub** endpoints | Same-region peering |
| Singapore spoke | Agent download (`s3.ap-southeast-1`) | Singapore hub S3 endpoint | Same-region peering |
| Tokyo / Ireland spoke | Agent download (`s3.ap-southeast-1`) | **Singapore** hub S3 endpoint | Cross-region peering (spoke -> Singapore hub) |

### CIDR plan (no overlaps, as peering requires)

| Region | Hub | Spoke 1 | Spoke 2 | Hub subnet | Spoke subnets |
|---|---|---|---|---|---|
| Singapore `ap-southeast-1` | 10.0.0.0/16 | 10.10.0.0/16 | 10.20.0.0/16 | 10.0.2.0/24 | 10.10.251.0/24, 10.20.251.0/24 |
| Tokyo `ap-northeast-1` | 10.1.0.0/16 | 10.11.0.0/16 | 10.21.0.0/16 | 10.1.2.0/24 | 10.11.251.0/24, 10.21.251.0/24 |
| Ireland `eu-west-1` | 10.2.0.0/16 | 10.12.0.0/16 | 10.22.0.0/16 | 10.2.2.0/24 | 10.12.251.0/24, 10.22.251.0/24 |

---

## 2. Folder layout

Each folder is its own Terraform root with its own state. No modules are used.

```text
singapore/  tokyo/  ireland/       one root per region (identical files except variables.tf)
  versions.tf, providers.tf        provider + default tags
  hub-vpc.tf                       hub VPC, private subnet, route table
  spoke-vpcs.tf                    spoke1 + spoke2 VPC, subnet, route table
  peering.tf                       spoke1<->hub, spoke2<->hub (same region) + routes
  security-groups.tf               hub endpoint SG (443 in from spokes), spoke SGs (443 out to hub)
  vpc-endpoints.tf                 ssm, ssmmessages, ec2messages (+ s3 when enable_s3_endpoint = true)
  route53-phz.tf                   one PHZ per endpoint, A record -> endpoint ENI IP, attached to hub + spokes
  iam.tf                           role + instance profile with AmazonSSMManagedInstanceCore
  spoke-instances.tf               one instance per spoke, user_data installs the SSM agent
  variables.tf                     region, prefix, CIDRs, AMI, enable_s3_endpoint, agent_download_region
  outputs.tf                       IDs read by cross-region-peering/

cross-region-peering/              reads the 3 region states (terraform_remote_state)
  providers.tf                     aliases: singapore, tokyo, ireland
  region-states.tf                 loads ../<region>/terraform.tfstate outputs
  peering-tokyo-spokes-singapore-hub.tf     each Tokyo spoke   -> Singapore hub
  peering-ireland-spokes-singapore-hub.tf   each Ireland spoke -> Singapore hub
  remote-spokes-security-groups.tf          443: remote spokes -> Singapore endpoint SG
  remote-spokes-dns.tf             Singapore PHZs (incl. s3) attached to the 4 remote spokes

shared/install-ssm-agent.sh.tftpl  user_data used by all regions
amis/                              Packer template for the custom AMI (SSM agent removed)
archive/old-root-tf/               previous single-region files and old README (reference only)
```

### Region differences (`variables.tf` only)

| Variable | Singapore | Tokyo | Ireland |
|---|---|---|---|
| `region` | ap-southeast-1 | ap-northeast-1 | eu-west-1 |
| `ami_id` | ami-02b19faa781ad6638 | ami-01b926c971d0dc1ae | ami-01c76717ea57fa939 |
| `enable_s3_endpoint` | **true** | false | false |
| `agent_download_region` | ap-southeast-1 | ap-southeast-1 | ap-southeast-1 |

---

## 3. Key design points

### Why our own private hosted zones?
The endpoints use `private_dns_enabled = false`. Endpoint private DNS only works inside the VPC that owns the endpoint, so a spoke on the other side of a peering connection would still resolve the **public** IP. Instead, each endpoint gets a PHZ named after the service, such as `ssm.ap-southeast-1.amazonaws.com`. The PHZ has an apex A record pointing to the endpoint's ENI private IP, and it is associated with the hub and the spokes.

### Why an S3 *interface* endpoint, not a gateway endpoint?
A gateway endpoint is a route-table target and **can't be used across VPC peering**. An interface endpoint is an ENI with a private IP, so any peered VPC can reach it.

### Why only one S3 endpoint?
The SSM agent package is the same in every region, and the agent detects its region from instance metadata. All instances can therefore download from `amazon-ssm-ap-southeast-1` through the single Singapore S3 endpoint. Only the Singapore S3 PHZ is shared with the Tokyo and Ireland spokes.

### Why do remote spokes peer directly with the Singapore hub?
VPC peering is **not transitive**. A Tokyo spoke can't pass through the Tokyo hub to reach Singapore, so each remote spoke has its own peering with the Singapore hub.

### PHZ associations across regions
The zones are created with the hub VPC inline and `lifecycle { ignore_changes = [vpc] }`. Spokes, including cross-region spokes (using `vpc_region`), are added with `aws_route53_zone_association`, so applying one folder doesn't remove associations made by another.

### user_data timing
`user_data` runs **only at first boot**. The script retries the download **120 x 15 s (30 min)**, and each `wget` attempt times out after 10 s (`--timeout=10 --tries=1`) so it looks up DNS again on every try. It then runs `dpkg -i` and `systemctl enable --now amazon-ssm-agent`. The instances `depends_on` their routes, PHZ records and associations, and SG rules, so the network path is usually ready before the instance starts.

---

## 4. Deploy

Prerequisites: Terraform, AWS CLI v2, the Session Manager plugin, and the Packer AMI in each region.

**The order matters.** `cross-region-peering/` reads the other three states, and the Tokyo and Ireland instances need the Singapore S3 endpoint.

```bash
cd singapore               && terraform init && terraform apply
cd ../tokyo                && terraform init && terraform apply
cd ../ireland              && terraform init && terraform apply
cd ../cross-region-peering && terraform init && terraform apply
```

> Apply `cross-region-peering/` **within 30 minutes** of the Tokyo and Ireland instances launching. If you miss that window, the download has given up, so replace the instances in `tokyo/` and `ireland/`:
> ```bash
> terraform apply -replace=aws_instance.spoke1_instance01 -replace=aws_instance.spoke2_instance01
> ```

**Destroy in reverse order:** `cross-region-peering/` -> `ireland/` -> `tokyo/` -> `singapore/`.

---

## 5. Verify

### From your laptop

```bash
for r in ap-southeast-1 ap-northeast-1 eu-west-1; do
  aws ssm describe-instance-information --region $r \
    --query 'InstanceInformationList[].[InstanceId,PingStatus]' --output table
done
```
You should see 2 instances `Online` per region. Start a session using each region's `session_manager_commands` output:
```bash
aws ssm start-session --region ap-northeast-1 --target <instance-id>
```

### Inside an instance

Session Manager opens `sh`. Run `bash` first, and paste one command at a time.

```bash
nslookup ssm.<own-region>.amazonaws.com       # own hub: 10.0.2.x / 10.1.2.x / 10.2.2.x
nslookup s3.ap-southeast-1.amazonaws.com      # Singapore hub 10.0.2.x, from every region
sudo cat /var/log/user-data.log               # wget ... break -> dpkg -i -> "SSM Agent installation completed."
```

A `ValidationError` or `BadRequest` reply from `curl https://ssm.<region>.amazonaws.com/` is a **good** sign: TLS reached the endpoint, and only the request body was invalid.

### Verified results

| Instance | `ssm.<region>` resolves to | `s3.ap-southeast-1` resolves to | Result |
|---|---|---|---|
| Tokyo spoke2 | 10.1.2.52 (Tokyo hub) | 10.0.2.237 (Singapore hub) | Downloaded on attempt 1, agent 3.3.5828.0, Online |
| Ireland spoke | 10.2.2.42 (Ireland hub) | 10.0.2.237 (Singapore hub) | Online |

---

## 6. Troubleshooting

| Symptom | Cause | Fix |
|---|---|---|
| Instance never appears in SSM | Agent not downloaded: missing S3 PHZ, route, or SG rule | Check `/var/log/user-data.log`. Fix the path, then `-replace` the instance |
| `nslookup` returns a public IP | PHZ not associated with that spoke VPC | Check the associations in `route53-phz.tf` / `remote-spokes-dns.tf` |
| `local.singapore is object with no attributes` | `singapore/` not applied, or destroyed (empty state) | Apply `singapore/` first |
| Plan recreates endpoints or instances | Resources were deleted in the console | Let Terraform recreate them, and don't make changes in the console |
| `sh: tailsudo: not found` | Multi-line paste into the `sh` session | Press Enter, run `bash`, and paste one command at a time |

---

## 7. Concepts learned

| Concept | Takeaway |
|---|---|
| Interface vs gateway endpoint | Only an interface endpoint (an ENI with a private IP) works across peering |
| Endpoint private DNS | Only applies inside the endpoint's own VPC, so PHZs are needed for spokes |
| VPC peering | Not transitive. Cross-region peering needs a requester (`peer_region`) and an accepter |
| PHZ association | One zone can be attached to VPCs in other regions (`vpc_region`) |
| SSM agent >= 3.3.40.0 | Uses `ssmmessages` and doesn't need `ec2messages` (kept for older agents) |
| `for_each` with a conditional | `cond ? ["s3"] : []` creates the S3 endpoint in Singapore only |
| `terraform_remote_state` | Lets one root read the outputs of other roots |
| user_data | Runs once at first boot, so the network must be ready (`depends_on` + retries) |
