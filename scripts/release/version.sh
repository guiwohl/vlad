#!/bin/sh
set -eu

sed -n 's/^pub const PRODUCT_VERSION: str = "\(.*\)"$/\1/p' packages/contract/identity.blood | grep -x '[0-9]*\.[0-9]*\.[0-9]*'
