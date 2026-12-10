#!/usr/bin/env bash
# Tolak domain internal (digitalservice dan jabarprov, termasuk subdomain) di file ter-track. File biner (-I) tidak diperiksa.
# Titik di pola di-escape supaya skrip ini tidak menandai dirinya sendiri.
git grep -nIiE 'digitalservice\.id|jabarprov\.go\.id'
case $? in
  0) echo "Domain internal ditemukan di baris di atas: ganti dengan contoh netral, mis. registry.example.com." >&2; exit 1 ;;
  1) exit 0 ;;
  *) echo "git grep gagal: penjaga domain internal tidak bisa memeriksa." >&2; exit 2 ;;
esac
