{-# LANGUAGE DuplicateRecordFields #-}

module Data.Args
  ( Arg (..),
    Value (..),
    ValueCallback (..),
    Parser,
    ParseResult (..),
    newParser,
    newSubcommand,
    parse,
  )
where

import Data.List (find)

newtype Arg
  = Arg [String]
  deriving (Show, Eq)

data Value
  = String String
  | Integer Integer
  | Bool Bool
  | Decimal Double
  deriving (Show, Eq)

newtype ValueCallback = ValueCallback (String -> Either String Value)

data Parser = Parser
  { name :: String,
    args :: [(Arg, Maybe ValueCallback)],
    subcommand :: Maybe Parser
  }

data ParseResult = ParseResult
  { args :: [(Arg, Value)],
    positional :: [String],
    subcommand :: Maybe (String, ParseResult)
  }
  deriving (Show, Eq)

newParser :: [(Arg, Maybe ValueCallback)] -> Maybe Parser -> Parser
newParser = newSubcommand "__ROOT__"

newSubcommand :: String -> [(Arg, Maybe ValueCallback)] -> Maybe Parser -> Parser
newSubcommand commandName args subcommand
  | null commandName = error "Empty subcommand name"
  | any (null . innerArg) args = error "Arg has no names"
  | any (any null . innerArg) args = error "Empty arg name"
  | hasDupes $ concatMap innerArg args = error "Duplicate arg names"
  | hasDupes $ concatMap innerArg args ++ innerSub subcommand = error "Arg and subcommand share a duplicate name"
  | otherwise = Parser commandName args subcommand
  where
    innerArg (Arg s, _) = s

    innerSub (Just s) = [name s]
    innerSub Nothing = []

    duplicates [] = []
    duplicates (x : xs)
      | x `elem` xs = x : duplicates (filter (/= x) xs)
      | otherwise = duplicates xs

    hasDupes = not . null . duplicates

parse :: Parser -> [String] -> Either String ParseResult
parse Parser {args = argSpecs, subcommand = command} =
  parse' (ParseResult [] [] Nothing)
  where
    finish (ParseResult as ps ss) = ParseResult (reverse as) (reverse ps) ss

    parse' :: ParseResult -> [String] -> Either String ParseResult
    parse' result@(ParseResult as ps ss) values = case values of
      [] -> Right (finish result)
      "--" : rest -> Right (ParseResult (reverse as) (reverse ps ++ rest) ss)
      h : t -> case find (\(Arg aliases, _) -> h `elem` aliases) argSpecs of
        Just (arg, Just (ValueCallback callback)) -> case t of
          value : rest -> do
            parsed <- callback value
            parse' (ParseResult ((arg, parsed) : as) ps ss) rest
          [] -> Left ("Missing arg value: " ++ h)
        Just (arg, Nothing) ->
          parse' (ParseResult ((arg, Bool True) : as) ps ss) t
        Nothing -> case command of
          Just child | name child == h -> do
            parsed <- parse child t
            Right (finish (ParseResult as ps (Just (h, parsed))))
          _ -> parse' (ParseResult as (h : ps) ss) t
