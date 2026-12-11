# AWS Region strategy for the 330-project portfolio

**Portfolio default:** US East (N. Virginia) — `us-east-1`  
**Decision date:** 2026-12-11  
**Applies to:** default AWS Region for portfolio training labs, reproducible demos, and non-production project deployments.

## Decision

Use `us-east-1` as the single default Region across the 300 Cloud Engineering, DevOps, and Cybersecurity learning repositories and the 30 planned application repositories.

This is a standard default, not a promise that every AWS service, feature, quota, instance family, model, or managed capability exists in every Region. AWS operates multiple Regions and explicitly advises selecting based on the services/features required and user proximity. AWS's regional service list is updated daily. Check the exact service and feature before a project is accepted; do not assume that a service's presence means every feature is enabled in that Region.

## Why N. Virginia

1. **Broadest common-service coverage candidate.** An independent tracker snapshot last updated 2026-10-23 reported 394 of 406 tracked AWS services for `us-east-1`, compared with 346 for Ireland and 339 for Frankfurt. These are third-party counts, not an AWS guarantee and not a current authoritative entitlement. They are directional evidence only; AWS's daily regional product list is authoritative.
2. **Six Availability Zones.** AWS's current Region table lists six AZs for `us-east-1`, against three each for Ireland and Frankfurt. This provides more AZ choices for labs that demonstrate multi-AZ design; actual account availability and service-specific AZ support must still be checked.
3. **Security and edge integration.** AWS documents Region-specific behavior for CloudFront and WAF and documents WAF/CloudWatch Logs availability in `us-east-1` for its newer project-based account experience. This is relevant to portfolio security, edge, logging, and monitoring exercises. Global services may still have their own control-plane/data-residency rules.
4. **Standardization.** One default simplifies lab instructions, environment variables, evidence collection, cleanup audits, cost estimates, and reproducibility across the portfolio.

## Nigeria latency trade-off

An independent October 2026 latency report measured median AWS round-trip latency from its Nigerian measurement point at approximately 55.8 ms to Cape Town, 98.5 ms to London, 106 ms to Paris, and 112 ms to Frankfurt. The report used only one Nigerian city and relatively small sample counts, so these values are indicative—not a guarantee of the user's ISP or application response time. Dublin was not reported in that month's AWS results; the September report showed 114 ms with eight samples.

Cape Town is attractive for latency-sensitive African user traffic, but it has lower broad service coverage in the same independent tracker snapshot and is an opt-in Region. AWS's Lagos Local Zone is an extension of the Cape Town parent Region (`af-south-1`), not a complete Region with the entire AWS catalogue. It is therefore not the single common Region for all 330 projects.

## Europe policy: Germany and Ireland

- **Ireland (`eu-west-1`)** is the preferred European exception when an EU-hosted project needs the broader of the two compared European service sets in the independent tracker snapshot, or when Irish hosting is deliberately chosen.
- **Frankfurt (`eu-central-1`)** is the preferred exception when German data location, customer requirements, or Germany-specific operations are the reason for the deployment.
- Do not deploy EU customer data in the US merely to preserve the portfolio default. Legal, contractual, and customer data-location requirements override the default.

These exceptions do not require changing the portfolio default or migrating existing labs. A single AWS account can work with multiple enabled Regions; resources remain in the Region where they are created.

## Portfolio implementation rule

- Project templates should default `AWS_REGION` and CLI examples to `us-east-1`.
- Always pass an explicit Region to AWS CLI/SDK deployment commands; do not depend on whichever Region a developer last selected in the console.
- Each project's evidence manifest must record the Region and the source commit SHA.
- Before implementation, check AWS's live regional service table for each service/feature that the project actually uses.
- If a required capability is unavailable in `us-east-1`, document the exception in that project's README and deployment manifest. Do not silently substitute services or move unrelated projects.
- Where a project demonstrates multi-region architecture, use multiple Regions intentionally as part of the lesson; this is not a change to the default Region policy.

## Project 001 live-lab setting

Project 001's deployment script already accepts an explicit `--region` and its examples use `us-east-1`. The local AWS CLI profile `project001-live` now has the Region field set to `us-east-1`. This does not prove authentication: the browser-based sign-in has not completed, and the profile has no confirmed AWS identity yet. No AWS resources have been created.

The live lab remains blocked until AWS sign-in completes and `aws sts get-caller-identity --profile project001-live` succeeds. A successful identity check is still not permission to deploy; the account, budget, Region, change set, and cost acknowledgement must be verified under the existing release gates.

## Sources and decision evidence

- [AWS Regions and Availability Zones](https://docs.aws.amazon.com/global-infrastructure/latest/regions/aws-regions.html) — Region/AZ inventory and AWS Region selection guidance.
- [AWS Services by Region](https://aws.amazon.com/about-aws/global-infrastructure/regional-product-services/) — authoritative daily-updated service availability list.
- [AWS Regions for your projects](https://docs.aws.amazon.com/accounts/latest/reference/project-regions.html) — global services, services with Region-specific availability, CloudFront/WAF considerations, and the `us-east-1` WAF/CloudWatch Logs note for the project-based account experience.
- [AWS Local Zones: available locations](https://docs.aws.amazon.com/local-zones/latest/ug/available-local-zones.html) — Lagos Local Zone and Cape Town parent Region.
- [Nigeria latency report, October 2026](https://pingcloud.io/best-region-by-country/2026-10/nigeria/) — independent, small-sample latency measurements.
- [Independent AWS service coverage tracker](https://aws-services.synepho.com/) — third-party regional counts; its indexed data snapshot is dated 2026-10-23, so treat it as a directional comparison only.

**Final decision:** `us-east-1` is the portfolio-wide default. Ireland and Frankfurt remain documented project-level exceptions. No single AWS Region can be promised to provide every AWS service or every feature indefinitely.