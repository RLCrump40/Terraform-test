terraform {
  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "=5.0.0"
    }
  }
}

provider "azurerm" {
  features {}
}

resource "azurerm_resource_group" "TerraTest" {
  name     = "terra-test-rg"
  location = "west us"
  tags = {
    environment = "test"
  }

}

resource "azurerm_virtual_network" "TerraTestVNet" {
  name                = "terra-test-vnet"
  location            = azurerm_resource_group.TerraTest.location
  resource_group_name = azurerm_resource_group.TerraTest.name
  address_space       = ["10.40.0.0/16"]

  tags = {
    environment = "dev"
  }

}

resource "azurerm_subnet" "TerraTestSubnet" {
  name                 = "terra-test-subnet1"
  resource_group_name  = azurerm_resource_group.TerraTest.name
  virtual_network_name = azurerm_virtual_network.TerraTestVNet.name
  address_prefixes     = ["10.40.1.0/24"]

}

resource "azurerm_network_security_group" "TerraTestNSG" {
  name                = "terra-test-nsg"
  location            = azurerm_resource_group.TerraTest.location
  resource_group_name = azurerm_resource_group.TerraTest.name

}

resource "azurerm_network_security_rule" "TerraTestSecRule" {
  name                        = "terra-test-inbound"
  priority                    = 300
  direction                   = "Inbound"
  access                      = "Deny"
  protocol                    = "*"
  source_port_range           = "*"
  destination_port_range      = "*"
  source_address_prefix       = "*"
  destination_address_prefix  = "*"
  resource_group_name         = azurerm_resource_group.TerraTest.name
  network_security_group_name = azurerm_network_security_group.TerraTestNSG.name

}

resource "azurerm_subnet_network_security_group_association" "TerraTestSubNetNSG" {
  subnet_id                 = azurerm_subnet.TerraTestSubnet.id
  network_security_group_id = azurerm_network_security_group.TerraTestNSG.id
}

resource "azurerm_public_ip" "TerraTestPublicIP" {
  name                = "terra-test-public-ip"
  resource_group_name = azurerm_resource_group.TerraTest.name
  location            = azurerm_resource_group.TerraTest.location
  allocation_method   = "Static"

  tags = {
    environment = "Test"
  }

}


resource "azurerm_network_interface" "TerraTestNIC" {
  name                = "terra-test-nic"
  location            = azurerm_resource_group.TerraTest.location
  resource_group_name = azurerm_resource_group.TerraTest.name

  ip_configuration {
    name                          = "internal"
    subnet_id                     = azurerm_subnet.TerraTestSubnet.id
    private_ip_address_allocation = "Dynamic"
    public_ip_address_id          = azurerm_public_ip.TerraTestPublicIP.id

  }
}

resource "azurerm_linux_virtual_machine" "TerraTestLinVM" {
  name                            = "terra-test-lin-vm"
  resource_group_name             = azurerm_resource_group.TerraTest.name
  location                        = azurerm_resource_group.TerraTest.location
  size                            = "Standard_D2alds_v6"
  admin_username                  = "terralabadmin"
  admin_password                  = "TerraLab987*"
  disable_password_authentication = false

  network_interface_ids = [azurerm_network_interface.TerraTestNIC.id]

  os_disk {

    caching              = "ReadWrite"
    storage_account_type = "Standard_LRS"

  }

  source_image_reference {
    publisher = "Canonical"
    offer     = "ubuntu-24_04-lts"
    sku       = "server"
    version   = "latest"

  }

}

resource "azurerm_resource_provider_registration" "azureterraform" {
  name = "Microsoft.AzureTerraform"
}