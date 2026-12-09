# Style de code

## Nommage

- **camelCase partout** (variables, fonctions, paramètres, types), dans tous les langages. Jamais de PascalCase ni de snake_case.
- **Globales et constantes** : `SCREAMING_SNAKE_CASE`.
- Noms en anglais, explicites : le nom remplace le commentaire.
- **Fonctions** : verbe + objet (`filterActiveAdultUsers`).
- **Primitifs** : pas de suffixe de type (`age`, `name`).
- **Listes** : suffixe `List` (`articleList`).
- **Types** : suffixe de nature (`userStruct`, `userClass`, `userInterface`, `colorEnum`).
- **Booléens** : préfixe `is`, sujet nommé (`isUserAdult`). Une fonction qui retourne un booléen commence aussi par `is`.

### Préfixes de flux

| Cas | Préfixe | Exemple |
|---|---|---|
| Paramètre lu seulement | `i` | `iUserList` |
| Paramètre modifié ou rempli | `io` | `ioFoundUser` |
| Variable locale retournée | `o` | `oActiveAdultUserList` |
| Variable locale de travail | aucun | `ageSum` |

Les préfixes se combinent avec `is` : `iIsTextBold`, `oIsUserAdult`.

## Mise en forme

- 4 espaces (YAML : 2).
- Guillemets doubles.
- Une espace après chaque virgule.
- Accolade ouvrante collée : `if (isUserLocked){`.
- `return(valeur);` avec parenthèses collées. Sans parenthèses en Go, Rust, Shell et C++ `decltype(auto)`.
- Peu d'imbrication : early return / `continue`.

## Commentaires

- Le moins possible : on renomme plutôt.
- En français quand nécessaires.
- Jamais de code commenté ni de `TODO`.

## Exemple

```ts
const MAX_LOGIN_ATTEMPTS = 3;

function filterActiveAdultUsers(iUserList: userInterface[], iMinimumAge: number): userInterface[]{
    const oActiveAdultUserList: userInterface[] = [];
    for (const user of iUserList){
        if (!user.isActive || !isUserAdult(user, iMinimumAge)){
            continue;
        }
        oActiveAdultUserList.push(user);
    }
    return(oActiveAdultUserList);
}
```

## Commits

`<type>: <action à l'infinitif, en français>` — types : `feat`, `fix`, `docs`, `refactor`, `chore`. Titre ≤ 50 caractères, un commit = un changement.
