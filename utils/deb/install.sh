sudo mkdir -p -m 755 /etc/apt/keyrings
wget -qO - 'https://gitsecret.jfrog.io/artifactory/api/gpg/key/public' | sudo gpg --batch --yes --dearmor -o /etc/apt/keyrings/git-secret.gpg
echo 'deb [signed-by=/etc/apt/keyrings/git-secret.gpg] https://gitsecret.jfrog.io/artifactory/git-secret-deb git-secret main' | sudo tee /etc/apt/sources.list.d/git-secret.list > /dev/null
sudo apt-get update && sudo apt-get install -y git-secret

# Testing, that it worked:
git secret --version
