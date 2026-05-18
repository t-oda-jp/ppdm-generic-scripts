#!/bin/bash
set -o pipefail

log() { echo "$(date '+%Y-%m-%d %H:%M:%S') $*" | tee -a /var/log/etcd/ppdm.log; }

log "BACKUP_LEVEL=${BACKUP_LEVEL:-?}  LAST_BACKUP_TIME=${LAST_BACKUP_TIME:-not set}"

# etcd is full backup only
if [[ "${BACKUP_LEVEL:-}" != "FULL" ]]; then
    log "ERROR: etcd support FULL only."
    [[ -n "${BACKUP_RESPONSE_FILEPATH:-}" ]] && \
        echo '{ "ddBackupPath": [""], "error": { "errorMessage": "etcd supports FULL backup only" } }' \
        > "${BACKUP_RESPONSE_FILEPATH}"
    exit 1
fi

OUT="${DD_TARGET_DIRECTORY}/etcd/$(hostname -s)/$(date '+%Y%m%d_%H%M%S')"
mkdir -p "${OUT}"
mkdir -p /var/log/etcd

log "Saving etcd snapshot to ${OUT}/etcd.db"

if ! ETCDCTL_API=3 /usr/local/bin/etcdctl snapshot save "${OUT}/etcd.db" \
    --endpoints=https://127.0.0.1:2379 \
    --cacert=/etc/kubernetes/pki/etcd/ca.crt \
    --cert=/etc/kubernetes/pki/etcd/healthcheck-client.crt \
    --key=/etc/kubernetes/pki/etcd/healthcheck-client.key \
    >> /var/log/etcd/ppdm.log 2>&1; then
    log "ERROR: etcdctl snapshot save failed"
    [[ -n "${BACKUP_RESPONSE_FILEPATH:-}" ]] && \
        echo '{ "ddBackupPath": ["'"${OUT}"'"], "error": { "errorMessage": "etcdctl snapshot save failed" } }' \
        > "${BACKUP_RESPONSE_FILEPATH}"
    exit 1
fi

ETCDCTL_API=3 /usr/local/bin/etcdctl snapshot status "${OUT}/etcd.db" \
    >> /var/log/etcd/ppdm.log 2>&1

log "Snapshot saved successfully: ${OUT}/etcd.db"

[[ -n "${BACKUP_RESPONSE_FILEPATH:-}" ]] && \
    echo '{ "ddBackupPath": ["'"${OUT}"'"] }' > "${BACKUP_RESPONSE_FILEPATH}"

exit 0