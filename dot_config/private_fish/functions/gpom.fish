function gpom
  # Get the current git branch name
  set -l current_branch (git rev-parse --abbrev-ref HEAD 2>/dev/null)

  # Check if we are in a git repository and got a branch name
  if test -z "$current_branch"
    echo "Not a git repository."
    return 1
  end

  # Check the branch and push accordingly
  switch "$current_branch"
    case main
      echo "Pushing to origin main..."
      git push origin main $argv
    case master
      echo "Pushing to origin master..."
      git push origin master $argv
    case '*'
      echo "Not on main or master branch. You are on: $current_branch"
      echo "Aborting push."
      return 1
  end
end
