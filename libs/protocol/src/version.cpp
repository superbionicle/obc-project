#include <obc/protocol/version.hpp>
#include "obc_version.hpp"

namespace obc{
    std::string_view version() noexcept{
        return OBC_VERSION_STRING;
    }
}
