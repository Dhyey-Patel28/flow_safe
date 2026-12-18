// Generated from test/fixtures/crypto (made by tool/flowsafe_backup.py with
// pyca/cryptography). Embedded because device tests cannot read host files.
// ignore_for_file: lines_longer_than_80_chars

const vectorsJson = r'''{
  "generatedBy": "pyca cryptography (OpenSSL)",
  "argon2id": [
    {
      "password": "correct horse battery staple",
      "salt": "000102030405060708090a0b0c0d0e0f",
      "memoryKiB": 65536,
      "passes": 3,
      "lanes": 1,
      "key": "0d1a3c6523c8f06e4e0af9c515aa5b5448cfebd6838f2d52c3d8b6ef8ddc3c2e"
    },
    {
      "password": "pässwörd ✓ 🌸",
      "salt": "a5a5a5a5a5a5a5a5a5a5a5a5a5a5a5a5",
      "memoryKiB": 8192,
      "passes": 1,
      "lanes": 1,
      "key": "3190721ccba726bb2b5cfa85e58483338ef5953da9a804af8f80833c7a24a061"
    },
    {
      "password": "short",
      "salt": "101112131415161718191a1b1c1d1e1f",
      "memoryKiB": 19456,
      "passes": 2,
      "lanes": 1,
      "key": "3e1229f2fed1edc14e190cff9c2cdcb850eaaa5a6fc25c6720dd0fcaac69f1f4"
    },
    {
      "password": "lanes",
      "salt": "07070707070707070707070707070707",
      "memoryKiB": 8192,
      "passes": 2,
      "lanes": 4,
      "key": "640812ce8e5f6a19838bb01f000d43fba68441a40bcecddd7bb3a42cfe77f5fb"
    }
  ],
  "aes256gcm": {
    "key": "000102030405060708090a0b0c0d0e0f101112131415161718191a1b1c1d1e1f",
    "nonce": "6465666768696a6b6c6d6e6f",
    "aad": "464c4f575341464520686561646572206279746573",
    "plaintext": "466c6f773a20686561767920c2b7207061696e203620c2b7206e6f74653a206372616d707320f09f8cb8",
    "ciphertextAndTag": "0e77b11143c93efb5f1426c818d24a8d23ab682abd4c31c587bfc33c9e99852be6882db03f326b9b714b4826d3f1563b833a9758c87fa752f9ba"
  }
}''';

const pythonMadeBackupBase64 =
    'RkxPV1NBRkUBAQABAAAAAAADARAIYt9zJCmtYUsa4v8vXXDhAQyaXeBCRNvci4nZenYYdZfIpGmcjUT5Hw67HhlhWg7np8CePhc1bZFW++K3E5rySRI3PDCX6Lg1/AKHlMH/p5D/rtAflCetbAr9fY2Qz1WB+s3Oslh4mQKpURwvRDYmeK84VH11MoU5pUx+tOzvW8oCUDEWBANEPlUFZUiYF/ZiiC9YW4HxbcWLgFgtMOLzhLM1nxuzE2wXFPCGp6J5HEIMUXtElMMY0DHMGQOh9GXPDhfAQvwNRpHX5e6fmqSWS8auqY+V6Pd0TMR1blNyqf8ExWltgPIidwOtm22dkfVzAjAKnd6rVaXS6kdP+viOdljOA0QY3XHLo/GBVs0yxSnUpjPrSysv5ZvULQ68w+cdVitLpp0X+lx3qDPk4qOs57jn2njhaURCdNiFPJO4HMLlhY6zPnpjg0KHkDHOfTfIxYvNREdUQaUE/SYHJxBTDqBHMzKk0PVP/Tt8hmoOHYiLstwBHFZcqFA2USs6gk8taUo7INXJ5j+wYEQQMryhbHzL8JJnD1RRbUgJVUhgUyyMsNHrz72XxK9j3sMaXX6IfiOilTIFO0QZilNJVC35ad9S088aQ62hW/WdFdEfGLGIAOllll9fbpiFdVGiGALc2MNoCUvmavOTvwbYyMMnWIZikxnJevQ3mPB+KZP0Gq0ZxkgrN8uCyy6FzXXdHuF5NQHuPCHpHoEFeESAcVTmkleQelAAUzfr9ea2xxJVv7+oQR8xhCnJ/s3gZx1wadOJWkcGc7cqX3squl3NMlAsGzm9RFzZ5jvIWs1g/aGm8cNZ5uxBAg/gl5HjiZLMGNjM1l226nHwOUTCTVmf7AJpxZs/pJeWvIwU6bZKnn0iJz3KCf2Yp+tX6qucZxfpaLw17/0KVfs0nVapTy/r4x2OiNPS2c71KzOfi/A=';

const pythonMadePayloadBase64 =
    'eyJmb3JtYXQiOiAiZmxvd3NhZmUtZGF0YSIsICJ2ZXJzaW9uIjogMSwgImV4cG9ydGVkQXQiOiAiMjAyNi0xMS0wMlQxMDowMDowMC4wMDBaIiwgInNldHRpbmdzIjogeyJub3RpZmljYXRpb25Qcml2YWN5TW9kZSI6ICJoZWxwZnVsIiwgIm9uYm9hcmRpbmdDb21wbGV0ZWQiOiB0cnVlfSwgImRheUxvZ3MiOiBbeyJpZCI6ICJweS0xIiwgImRhdGUiOiAiMjAyNi0wMS0wNSIsICJmbG93IjogImhlYXZ5IiwgInBhaW4iOiA2LCAibm90ZSI6ICJtYWRlIGJ5IHRoZSBQeXRob24gdG9vbCIsICJjcmVhdGVkQXQiOiAiMjAyNi0wMS0wNVQwODowMDowMC4wMDBaIiwgInVwZGF0ZWRBdCI6ICIyMDI2LTAxLTA1VDA4OjAwOjAwLjAwMFoifSwgeyJpZCI6ICJweS0yIiwgImRhdGUiOiAiMjAyNi0wMS0wNiIsICJmbG93IjogbnVsbCwgInBhaW4iOiBudWxsLCAibm90ZSI6ICJub3RlIG9ubHksIGZsb3cgdW5rbm93biIsICJjcmVhdGVkQXQiOiAiMjAyNi0wMS0wNlQwODowMDowMC4wMDBaIiwgInVwZGF0ZWRBdCI6ICIyMDI2LTAxLTA2VDA5OjMwOjAwLjAwMFoifV0sICJzeW1wdG9tTG9ncyI6IFt7ImlkIjogInB5LXMxIiwgImRhdGUiOiAiMjAyNi0wMS0wNSIsICJzeW1wdG9tSWQiOiAiaGVhZGFjaGUiLCAic2V2ZXJpdHkiOiAyLCAibm90ZSI6IG51bGx9XX0=';
