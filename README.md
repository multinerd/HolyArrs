# AS OF HOLYARRS RELEASE 1.4.0, THIS REPO WILL BE MADE OBSOLETE.


# HolyArrs CIFS Override

An independent HolyArrs distribution providing an explicit, experimental override for configuration directories hosted on SMB/CIFS storage.

- Upstream: [HolyArrs/HolyArrs](https://github.com/HolyArrs/HolyArrs)
- Source: [multinerd/holyarrs-cifs](https://github.com/multinerd/holyarrs-cifs)
- Container image: `multinerd/holyarrs-cifs:latest`
- License: AGPL-3.0

> **Important:** This override is maintained independently of upstream HolyArrs. SMB/CIFS configuration storage remains unsupported upstream. Local storage is recommended for production databases.

## Overview

HolyArrs normally refuses to start when `/config` resides on a network filesystem. This distribution adds an opt-in exception for SMB/CIFS without disguising the filesystem type or requiring FUSE, privileged containers, additional capabilities, or host-side software installation.

The override recognizes `cifs`, `smb`, `smb2`, and `smb3`. Other network filesystem restrictions remain unchanged. Existing upstream exceptions are preserved.

## Configuration

| Environment variable | Default | Description |
| --- | --- | --- |
| `HOLYARRS_ALLOW_CIFS_FOLDER` | Disabled | Set to `1` to permit SMB/CIFS configuration storage. |

Add the following to the container environment or environment file:

```dotenv
HOLYARRS_ALLOW_CIFS_FOLDER=1
```

When enabled on recognized SMB storage, HolyArrs uses its existing rollback-journal database mode:

| SQLite setting | Standard local mode | CIFS override mode |
| --- | --- | --- |
| Journal mode | WAL | DELETE |
| Synchronous | NORMAL | FULL |
| Busy timeout | 5 seconds | 15 seconds |

Startup logs and health diagnostics warn that the configuration filesystem is unsupported. The override does not change database settings for ordinary local storage.

## Docker deployment

Once the image has been published, pull it with:

```sh
docker pull multinerd/holyarrs-cifs:latest
```

### Docker Compose

```yaml
services:
  holyarrs:
    image: multinerd/holyarrs-cifs:latest
    ports:
      - "6262:6262"
    env_file:
      - ./holyarrs.env
    volumes:
      - /path/to/mounted/smb/config:/config
```

Replace the example path with an existing SMB mount. Add media and download mounts as required by the upstream application.

### Docker Swarm

Docker-managed CIFS volumes can be used instead of host bind mounts:

```yaml
services:
  holyarrs:
    image: multinerd/holyarrs-cifs:latest
    env_file:
      - ./holyarrs.env
    ports:
      - "6262:6262"
    volumes:
      - holyarrs-config:/config
    deploy:
      replicas: 1
      update_config:
        order: stop-first
      rollback_config:
        order: stop-first

volumes:
  holyarrs-config:
    driver: local
    driver_opts:
      type: cifs
      device: "//NAS_ADDRESS/SHARE"
      o: "addr=NAS_ADDRESS,username=USERNAME,password=PASSWORD,vers=3.1.1,prefixpath=path/to/config,uid=1000,gid=1000,file_mode=0664,dir_mode=0775"
```

Replace all placeholders and match the mount ownership to the container's configured UID/GID. Do not commit real SMB credentials. Docker volume options may expose credentials to administrators with Docker API access. Every eligible node must support CIFS and have network access to the share.

Deploy with `docker stack deploy -c compose.yml holyarrs`. For private images, authenticate first and add `--with-registry-auth`.

## Build from source

The build uses the upstream multi-stage Dockerfile with a patch application and regression-test step. Place `Dockerfile.cifs` and `allow-cifs.patch` in the root of the matching upstream source tree.

```sh
docker build -f Dockerfile.cifs -t multinerd/holyarrs-cifs:latest .
```

The build checks that the patch applies, runs `TestCustomCIFSOverride`, and compiles the modified application. If upstream changes invalidate the patch, the build fails rather than silently omitting the override.

### Publish

Repository maintainers can authenticate and publish the image using:

```sh
docker login
docker push multinerd/holyarrs-cifs:latest
```

Publish the corresponding source and build instructions for each distributed version. Prefer immutable version tags for reproducible deployments.

## Automated publishing

The GitHub Actions workflow at `.github/workflows/publish.yml` checks upstream `main` hourly, on changes to the build recipe, and on manual dispatch. It builds Linux amd64 images. Each build is identified by the upstream commit and a hash of the build recipe. Existing images are reused; failed patch checks or regression tests prevent publication.

Configure repository Actions secrets `DOCKERHUB_USERNAME` and `DOCKERHUB_TOKEN` (a Docker Hub access token with write access). Enable scheduled workflows if using a fork. Run the workflow manually once from the Actions tab.

Successful builds publish a corresponding source archive in GitHub Releases before pushing the commit-specific Docker tag and promoting `latest`. The repository must be publicly accessible for public source distribution. The workflow tracks upstream main, not stable releases. Review failures and update the patch or Dockerfile as necessary; the custom Dockerfile is maintained separately from upstream and does not automatically inherit upstream build recipe changes.

## Operational limitations

- Run only one instance against a configuration directory. Swarm replica limits and stop-first updates do not fence failed or partitioned nodes.
- Pin the service to a single node during initial testing. Ensure the old instance is stopped before moving it to another node.
- Stop HolyArrs before copying or backing up its database files.
- SMB locking, caching, network interruptions, and server failures can still cause database corruption or data loss. Rollback journaling and full synchronization reduce some risks but do not guarantee integrity.
- The included regression test simulates filesystem classification and checks database settings and read/write behavior. It does not validate real SMB behavior. Full image build and live deployment validation have not yet been completed.

## Support and upstream compatibility

Report override-specific issues to this distribution's repository. Reproduce general application issues using an unmodified upstream image on supported local storage before reporting them upstream.

When updating the upstream source, review the patch, run the regression tests, rebuild the image, and validate the deployment before publishing a new version.

## License and attribution

This distribution is derived from [HolyArrs](https://github.com/HolyArrs/HolyArrs), licensed under the GNU Affero General Public License v3.0. The modifications are distributed under the same license. Retain upstream copyright notices and license files and provide the complete corresponding source for distributed images.
