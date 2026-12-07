{-# LANGUAGE LambdaCase #-}

module Args where

import Data.Args qualified as AG
import Data.Functor ((<&>))
import Data.Maybe (fromMaybe)

data Subcommand = Install [String] deriving (Show, Eq)

data Cli = Cli
  { help :: Bool,
    version :: Bool,
    config :: Maybe String,
    subcommand :: Maybe Subcommand
  }
  deriving (Show, Eq)

helpStr :: String
helpStr = "TODO"

versionStr :: String
versionStr = "dpm 0.1.0.0"

parse :: [String] -> Either String Cli
parse s = AG.parse parser s <&> decodeResult
  where
    helpArg = ["-h", "--help"]
    versionArg = ["-v", "--version"]
    configArg = ["-c", "--config"]

    installCmd = "install"

    parser =
      AG.newParser
        [ (helpArg, Nothing),
          (versionArg, Nothing),
          (configArg, Just $ pure . AG.String)
        ]
        [AG.newSubcommand installCmd [] []]

    decodeResult r =
      let help =
            fromMaybe False $
              lookup helpArg (AG.args r) >>= \case
                AG.Bool b -> pure b
                _ -> error "Invalid parser"
          version =
            fromMaybe False $
              lookup versionArg (AG.args r) >>= \case
                AG.Bool b -> pure b
                _ -> error "Invalid parser"
          config =
            lookup configArg (AG.args r) >>= \case
              AG.String b -> pure b
              _ -> error "Invalid parser"
          subcommand = case AG.subcommand r of
            Just (name, cmd)
              | name == installCmd -> Just $ Install $ AG.positional cmd
              | otherwise -> error "Invalid parser"
            Nothing -> Nothing
       in Cli help version config subcommand
