# Created on March 4 14:56:16 2026
# @author: kambana

@load base/protocols/conn
@load base/protocols/ssl

module RabbitMQ;

export {
    type ConnInfo: record {
        src_port: string &log;
        dst_port: string &log;
        proto: string &log;
        service: string &log;
        duration: double &log;

        src_bytes: string &log;
        dst_bytes: string &log;
        conn_state: string &log;
        missed_bytes: string &log;
        src_pkts: string &log;
        src_ip_bytes: string &log;
        dst_pkts: string &log;
        dst_ip_bytes: string &log;

        ssl_version: string &log;
        ssl_cipher: string &log;
        ssl_resumed: string &log;
        ssl_established: string &log;

        weird_name: string &log;
        weird_addl: string &log;
        weird_notice: string &log;
    };
}

# Enable packet and IP-byte counters.
redef use_conn_size_analyzer = T;

# SSL correlation table.
type SSLExtra: record {
    version: string;
    cipher: string;
    resumed: string;
    established: string;
};

global ssl_map: table[string] of SSLExtra = table();

# Store active connection identifiers.
global active_connections: table[string] of conn_id = table();

# Sampling interval.
global sampling_interval: interval = 400msec;


# SSL information.
event SSL::log_ssl(rec: SSL::Info)
{
    ssl_map[rec$uid] = [
        $version     = rec?$version ? rec$version : "NaN",
        $cipher      = rec?$cipher ? rec$cipher : "NaN",
        $resumed     = rec?$resumed && rec$resumed ? "T" : "F",
        $established = rec?$established && rec$established ? "T" : "F"
    ];
}


# Register new connections.
event new_connection(c: connection)
{
    active_connections[c$uid] = c$id;
}


# Remove connections after their finalization.
event connection_state_remove(c: connection)
{
    delete active_connections[c$uid];
}


# Periodic statistics collection.
event collect_connection_stats()
{
    for ( uid in active_connections )
    {
        # Refresh the connection and endpoint counters.
        local c = lookup_connection(active_connections[uid]);

        # Default values.
        local service_val: string = "NaN";
        local ssl_version_val: string = "NaN";
        local ssl_cipher_val: string = "NaN";
        local ssl_resumed_val: string = "F";
        local ssl_established_val: string = "F";
        local missed_bytes_val: string = "0";

        # Protocol.
        local proto_val: string = "unknown";

        if ( c$id$proto == 6 )
            proto_val = "tcp";
        else if ( c$id$proto == 17 )
            proto_val = "udp";
        else if ( c$id$proto == 1 )
            proto_val = "icmp";
        else
            proto_val = "protocol";

        # Service identification.
        if ( |c$service| > 0 )
            service_val = to_lower(join_string_set(c$service, ","));

        # Connection duration.
        local duration_val: double = c$duration / 1sec;

        # Missed bytes.
        if ( c?$conn )
            missed_bytes_val = fmt("%d", c$conn$missed_bytes);

        # SSL information, if already available.
        if ( uid in ssl_map )
        {
            ssl_version_val     = ssl_map[uid]$version;
            ssl_cipher_val      = ssl_map[uid]$cipher;
            ssl_resumed_val     = ssl_map[uid]$resumed;
            ssl_established_val = ssl_map[uid]$established;
        }

        # Build the same JSON record as the original script.
        local info = RabbitMQ::ConnInfo(

            $src_port = fmt("%d", port_to_count(c$id$orig_p)),
            $dst_port = fmt("%d", port_to_count(c$id$resp_p)),

            $proto = proto_val,
            $service = service_val,
            $duration = duration_val,

            $src_bytes = fmt("%d", c$orig$size),
            $dst_bytes = fmt("%d", c$resp$size),

            $conn_state = c?$conn && c$conn?$conn_state ? c$conn$conn_state : "NaN",
            
            $missed_bytes = missed_bytes_val,

            $src_pkts = c$orig?$num_pkts ?
                fmt("%d", c$orig$num_pkts) : "0",

            $src_ip_bytes = c$orig?$num_bytes_ip ?
                fmt("%d", c$orig$num_bytes_ip) : "0",

            $dst_pkts = c$resp?$num_pkts ?
                fmt("%d", c$resp$num_pkts) : "0",

            $dst_ip_bytes = c$resp?$num_bytes_ip ?
                fmt("%d", c$resp$num_bytes_ip) : "0",

            $ssl_version = ssl_version_val,
            $ssl_cipher = ssl_cipher_val,
            $ssl_resumed = ssl_resumed_val,
            $ssl_established = ssl_established_val,

            $weird_name = "NaN",
            $weird_addl = "NaN",
            $weird_notice = "F"
        );

        print to_json(info);
    }

    # Schedule the next collection.
    schedule sampling_interval {
        collect_connection_stats()
    };
}


# Start periodic collection.
event zeek_init()
{
    schedule sampling_interval {
        collect_connection_stats()
    };
}


# Final connection record.
# Retains the original Conn::Info-based statistics.
event Conn::log_conn(rec: Conn::Info)
{
    local duration_val: double = 0.0;

    if ( rec?$duration )
        duration_val = rec$duration / 1sec;

    local proto_val: string = "unknown";

    if ( rec$id$proto == 6 )
        proto_val = "tcp";
    else if ( rec$id$proto == 17 )
        proto_val = "udp";
    else if ( rec$id$proto == 1 )
        proto_val = "icmp";
    else
        proto_val = "protocol";

    local ssl_version_val: string = "NaN";
    local ssl_cipher_val: string = "NaN";
    local ssl_resumed_val: string = "F";
    local ssl_established_val: string = "F";

    if ( rec$uid in ssl_map )
    {
        ssl_version_val = ssl_map[rec$uid]$version;
        ssl_cipher_val = ssl_map[rec$uid]$cipher;
        ssl_resumed_val = ssl_map[rec$uid]$resumed;
        ssl_established_val = ssl_map[rec$uid]$established;

        delete ssl_map[rec$uid];
    }

    local info = RabbitMQ::ConnInfo(

        $src_port = fmt("%d", port_to_count(rec$id$orig_p)),
        $dst_port = fmt("%d", port_to_count(rec$id$resp_p)),

        $proto = proto_val,
        $service = rec?$service ? rec$service : "NaN",
        $duration = duration_val,

        $src_bytes = rec?$orig_bytes ?
            fmt("%d", rec$orig_bytes) : "0",

        $dst_bytes = rec?$resp_bytes ?
            fmt("%d", rec$resp_bytes) : "0",

        $conn_state = rec$conn_state,

        $missed_bytes = rec?$missed_bytes ?
            fmt("%d", rec$missed_bytes) : "0",

        $src_pkts = rec?$orig_pkts ?
            fmt("%d", rec$orig_pkts) : "0",

        $src_ip_bytes = rec?$orig_ip_bytes ?
            fmt("%d", rec$orig_ip_bytes) : "0",

        $dst_pkts = rec?$resp_pkts ?
            fmt("%d", rec$resp_pkts) : "0",

        $dst_ip_bytes = rec?$resp_ip_bytes ?
            fmt("%d", rec$resp_ip_bytes) : "0",

        $ssl_version = ssl_version_val,
        $ssl_cipher = ssl_cipher_val,
        $ssl_resumed = ssl_resumed_val,
        $ssl_established = ssl_established_val,

        $weird_name = "NaN",
        $weird_addl = "NaN",
        $weird_notice = "F"
    );

    print to_json(info);
}
