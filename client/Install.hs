{-# LANGUAGE LambdaCase #-}

module Install (install) where

import Install.Admin (isAdmin)

install :: FilePath -> IO ()
install path =
  isAdmin >>= \case
    True -> error "TODO"
    False -> fail "Installing packages must be done as an administrator."
