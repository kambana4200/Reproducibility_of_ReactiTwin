## Repository Directory Structure

This repository contains the files required to reproduce the experiments and analyses associated with the ReactiTwin artefact. The main directories are organised according to the different experimental activities as follows:

- **`Relation_Networks_Model`** contains the files required to reproduce the training of the Relation Network model used in the experiments.

- **`ReactiTwin`** contains the files required to reproduce the ReactiTwin artefact and its experimental execution.

- **`TTD_TTR_measurement_series`** contains the files associated with the experimental measurement campaigns for **Time-To-Detection (TTD)** and **Time-to-Remediation (TTR)**.

- **`Availability_measurement`** contains the files associated with the availability measurements of the Digital Twin prototype's web-based human–machine interface (HMI).

## ReactiTwin Measurement Campaign Laboratory Setup

The ReactiTwin measurement campaign is conducted using three preconfigured virtual machines (VMs): `ICS_DataStream`, `DT_Platform`, and `KaliLinux`. The following procedure describes the steps required to deploy the experimental environment and reproduce the measurements.

Once the experimental environment has been deployed, the measurement campaign runs autonomously for a **two-hour period**, without requiring further user intervention. Experimental observations are collected throughout this period.

1. **Download the virtual machines.** Download the three VirtualBox VM packages (`DT_Platform`, `ICS_DataStream`, and `KaliLinux`) from the following download link : **https://transfer.it/t/abPqbSw0BAoB**

2. **Extract and register the virtual machines.** Extract the downloaded archives. Using **Oracle VirtualBox 7.0 or later**, select **Open** and browse to the extracted directory of each VM. Select the corresponding `.vbox` configuration file to register the virtual machine. Repeat this operation for all three VMs.

3. **Start the ICS_DataStream virtual machine.** Start `ICS_DataStream` from VirtualBox and log in using the following credentials:
   - **Username:** `debian`
   - **Password:** `debian`

   This VM provides the data streams required by the data-driven digital twin during the measurement campaign. Keep it running throughout the experiment.

4. **Start the DT_Platform virtual machine.** Start `DT_Platform` from VirtualBox and log in using the following credentials:
   - **Username:** `debian`
   - **Password:** `Debian`

   After logging in, **wail 15 minutes** for the automatic initialisation of k8s pods and execution of the experimental scripts responsible for launching the ReactiTwin measurement campaign. Do not interrupt this initialisation phase. During this period, the `deploydt.service` systemd service automatically starts MicroK8s and deploys the ten containerised data-driven digital twins. **This PC run the BBC2_countermesure.py in virtualenv to detect in realtime backdoor-based command and control in pods including the datadriven digital twin platform**.
   **The backdoor binary file named `garance.elf` is embedded in the container image identified as     `dt-xxxinfected:x.0` inside this DT_Platform virtual machine and becomes active when the corresponding container is started**. The Docker Compose configuration files and their **associated container images (with or without backdoor binary) are available by inspecting the build history of the Docker images hosted in the following Docker Hub repository: https://hub.docker.com/u/andringitra**.
   
No stored data are required to operate the DT, as its model is entirely data-driven. However, all collected industrial data are backed up in an encrypted MariaDB container, which is excluded from ReactiTwin's rotation mechanism.

6. **Start the KaliLinux virtual machine.** Start `KaliLinux` from VirtualBox and log in using the following credentials:
   - **Username:** `kali`
   - **Password:** `kali`

   This VM provides access to the data-driven digital twin of a hot water cycle of a heat pump  within the experimental environment. Use the previously configured password to authenticate when accessing the digital twin. **The KaliLinux VM also automatically initiates a backdoor-based attack every five minutes against the containerised data-driven DT platform**, which is protected by the ReactiTwin MTD mechanism. This activity is initiated as part of the experimental scenario by the `fireup_experimentation.sh` script, which is scheduled for execution through crontab. 

8. **Retrieve the measurements and inspect the reactive Pod-rotation activity.** Return to the `DT_Platform` VM to access the measurement log files available on the `/home/zeek/Desktop` directory. The same VM provides two graphs, accessible through Firefox, displaying the activity associated with the reactive rotation of Kubernetes Pods. Open these graphs and select **Last 2 hours** as the observation period for both. This time range allows the Pod-rotation events associated with the Moving Target Defense (MTD) mechanism to be observed during the experimental campaign.

**Reproducibility considerations.** The three VMs must be started in the specified order to ensure that the data source is available before the digital-twin platform initialises. The 15-minute initialisation period of `DT_Platform` must be respected before starting the KaliLinux VM to ensure a good measurement campaign. To ensure consistency across repeated experiments, retain the supplied VM configurations such as **RAM 22GB, CPU (8 virtual CPUs)** and follow the reproducibility document in this repository for any modifications made to the experimental environment.


<!-- ## HOW TO CITE
### How to Cite

If you use, extend, or build upon this Digital Twin reference implementation in your research, please cite both the software release and the associated scientific publication.

### Scientific Publication

Please also cite the scientific publication describing the design, implementation, and research contributions associated with this Digital Twin reference implementation:

Article references. DOI: http://XXXXXXX 

### Citation Recommendation

When this reference implementation is used as part of an academic study, experimental evaluation, or research contribution, citing the associated scientific publication is recommended. 
-->
